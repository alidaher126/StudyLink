<?php

require_once __DIR__ . '/common.php';
require_once __DIR__ . '/auth_helpers.php';
require_once __DIR__ . '/session_helpers.php';
require_once __DIR__ . '/schedule_helpers.php';

$inTransaction = false;

try {
    $db = connectDatabase();
    $user = requireUser($db, ["tutor"]);

    $tutorId = $user["id"];

    // GET: Retrieve all slots for this tutor.
    if ($_SERVER["REQUEST_METHOD"] === "GET") {

        $stmt = $db->prepare(
            "SELECT a.*, s.name AS subject_name,
             r.name AS room_name, r.capacity,
             (
                SELECT COUNT(*)
                FROM reservations b
                WHERE b.slot_id = a.id
                AND b.status = 'booked'
             ) AS booked_count
             FROM availability_slots a
             JOIN subjects s ON a.subject_id = s.id
             JOIN rooms r ON a.room_id = r.id
             WHERE a.tutor_id = ?
             ORDER BY a.start_time"
        );

        $stmt->bind_param("i", $tutorId);
        $stmt->execute();

        $slots = $stmt->get_result()->fetch_all(
            MYSQLI_ASSOC
        );

        respond([
            "success" => true,
            "slots" => $slots
        ]);
    }

    // POST: Create, update or cancel a slot.
    $data = readJson();

    $action = $data["action"] ?? "create";
    $slotId = positiveId($data["slot_id"] ?? 0);

    if (!in_array(
        $action,
        ["create", "update", "cancel"],
        true
    )) {
        respond([
            "success" => false,
            "message" => "Invalid action"
        ], 400);
    }

    if ($action !== "create" && !$slotId) {
        respond([
            "success" => false,
            "message" => "Invalid slot"
        ], 400);
    }

    $db->begin_transaction();
    $inTransaction = true;

    lockSchedule($db);

    // Validate existing slot before editing or cancelling.
    if ($action !== "create") {

        $check = $db->prepare(
            "SELECT id FROM availability_slots
             WHERE id = ?
             AND tutor_id = ?
             AND status = 'open'
             AND start_time > UTC_TIMESTAMP()
             FOR UPDATE"
        );

        $check->bind_param("ii", $slotId, $tutorId);
        $check->execute();

        if (!$check->get_result()->fetch_assoc()) {
            rejectSchedule(
                $db,
                "Slot not found or cannot be modified",
                404
            );
        }

        $bookings = $db->prepare(
            "SELECT COUNT(*) AS total
             FROM reservations
             WHERE slot_id = ?
             AND status = 'booked'"
        );

        $bookings->bind_param("i", $slotId);
        $bookings->execute();

        $row = $bookings->get_result()->fetch_assoc();

        if ($row["total"] > 0) {
            rejectSchedule(
                $db,
                "Cannot modify a slot with reservations"
            );
        }
    }

    // Cancel a slot without deleting its history.
    if ($action === "cancel") {

        $stmt = $db->prepare(
            "UPDATE availability_slots
             SET status = 'cancelled'
             WHERE id = ? AND tutor_id = ?"
        );

        $stmt->bind_param("ii", $slotId, $tutorId);
        $stmt->execute();

        $db->commit();
        $inTransaction = false;

        respond([
            "success" => true,
            "message" => "Slot cancelled successfully"
        ]);
    }

    $subjectId = positiveId($data["subject_id"] ?? 0);
    $roomId = positiveId($data["room_id"] ?? 0);

    $start = $data["start_time"] ?? "";
    $end = $data["end_time"] ?? "";

    if (!$subjectId ||
        !$roomId ||
        !validDateTime($start) ||
        !validDateTime($end) ||
        $end <= $start ||
        $start <= gmdate("Y-m-d H:i:s")) {

        rejectSchedule($db, "Invalid slot details");
    }

    // Check whether subject and room exist.
    $check = $db->prepare(
        "SELECT
         EXISTS(SELECT id FROM subjects WHERE id = ?)
         AS subject_exists,
         EXISTS(SELECT id FROM rooms WHERE id = ?)
         AS room_exists"
    );

    $check->bind_param("ii", $subjectId, $roomId);
    $check->execute();

    $row = $check->get_result()->fetch_assoc();

    if (!$row["subject_exists"] ||
        !$row["room_exists"]) {

        rejectSchedule($db, "Invalid subject or room");
    }

    // Prevent room and tutor overlap.
    $conflict = $db->prepare(
        "SELECT id
         FROM availability_slots
         WHERE status = 'open'
         AND (tutor_id = ? OR room_id = ?)
         AND id <> ?
         AND start_time < ?
         AND end_time > ?"
    );

    $excludedId = $action === "create" ? 0 : $slotId;

    $conflict->bind_param(
        "iiiss",
        $tutorId,
        $roomId,
        $excludedId,
        $end,
        $start
    );

    $conflict->execute();

    if ($conflict->get_result()->num_rows > 0) {
        rejectSchedule(
            $db,
            "Time conflicts with another tutor or room slot"
        );
    }

    // Associate the subject with this tutor.
    $subject = $db->prepare(
        "INSERT IGNORE INTO tutor_subjects
         (tutor_id, subject_id)
         VALUES (?, ?)"
    );

    $subject->bind_param("ii", $tutorId, $subjectId);
    $subject->execute();

    if ($action === "create") {

        $stmt = $db->prepare(
            "INSERT INTO availability_slots
             (tutor_id, subject_id, room_id,
              start_time, end_time)
             VALUES (?, ?, ?, ?, ?)"
        );

        $stmt->bind_param(
            "iiiss",
            $tutorId,
            $subjectId,
            $roomId,
            $start,
            $end
        );

        $stmt->execute();

        $message = "Slot created successfully";

    } else {

        $stmt = $db->prepare(
            "UPDATE availability_slots
             SET subject_id = ?, room_id = ?,
             start_time = ?, end_time = ?
             WHERE id = ? AND tutor_id = ?"
        );

        $stmt->bind_param(
            "iissii",
            $subjectId,
            $roomId,
            $start,
            $end,
            $slotId,
            $tutorId
        );

        $stmt->execute();

        $message = "Slot updated successfully";
    }

    $db->commit();
    $inTransaction = false;

    respond([
        "success" => true,
        "message" => $message
    ]);

} catch (Throwable $error) {

    if ($inTransaction) {
        $db->rollback();
    }

    error_log($error->getMessage());

    respond([
        "success" => false,
        "message" => "Could not manage availability slot"
    ], 500);
}