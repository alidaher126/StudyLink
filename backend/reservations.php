<?php

require_once __DIR__ . '/common.php';
require_once __DIR__ . '/auth_helpers.php';
require_once __DIR__ . '/session_helpers.php';
require_once __DIR__ . '/schedule_helpers.php';

$inTransaction = false;

try {
    $db = connectDatabase();
    $user = requireUser($db, ["student"]);

    $studentId = $user["id"];

    // View my reservations.
    if ($_SERVER["REQUEST_METHOD"] === "GET") {

        $stmt = $db->prepare(
            "SELECT b.id, b.slot_id, b.status,
             a.start_time, a.end_time,
             s.name AS subject_name,
             u.full_name AS tutor_name,
             r.name AS room_name

             FROM reservations b
             JOIN availability_slots a ON b.slot_id = a.id
             JOIN subjects s ON a.subject_id = s.id
             JOIN users u ON a.tutor_id = u.id
             JOIN rooms r ON a.room_id = r.id

             WHERE b.student_id = ?
             ORDER BY a.start_time DESC"
        );

        $stmt->bind_param("i", $studentId);
        $stmt->execute();

        respond([
            "success" => true,
            "reservations" =>
                $stmt->get_result()->fetch_all(MYSQLI_ASSOC)
        ]);
    }

    // Book or cancel a reservation.
    $data = readJson();

    $slotId = positiveId($data["slot_id"] ?? 0);
    $action = $data["action"] ?? "book";

    if (!$slotId ||
        !in_array($action, ["book", "cancel"], true)) {

        respond([
            "success" => false,
            "message" => "Invalid reservation request"
        ], 400);
    }

    $db->begin_transaction();
    $inTransaction = true;

    lockSchedule($db);

    // Retrieve the slot and its capacity.
    $slot = $db->prepare(
        "SELECT a.start_time, a.end_time, r.capacity

         FROM availability_slots a
         JOIN rooms r ON a.room_id = r.id

         WHERE a.id = ?
         AND a.status = 'open'
         AND a.start_time > UTC_TIMESTAMP()

         FOR UPDATE"
    );

    $slot->bind_param("i", $slotId);
    $slot->execute();

    $details = $slot->get_result()->fetch_assoc();

    if (!$details) {
        rejectSchedule($db, "Slot is no longer available");
    }

    // Cancel an existing reservation.
    if ($action === "cancel") {

        $cancel = $db->prepare(
            "UPDATE reservations
             SET status = 'cancelled'
             WHERE student_id = ?
             AND slot_id = ?
             AND status = 'booked'"
        );

        $cancel->bind_param("ii", $studentId, $slotId);
        $cancel->execute();

        if ($cancel->affected_rows === 0) {
            rejectSchedule($db, "Reservation not found");
        }

        $db->commit();
        $inTransaction = false;

        respond([
            "success" => true,
            "message" => "Reservation cancelled successfully"
        ]);
    }

    // Check overlapping student reservations.
    $conflict = $db->prepare(
        "SELECT b.id
         FROM reservations b
         JOIN availability_slots a ON b.slot_id = a.id

         WHERE b.student_id = ?
         AND b.status = 'booked'
         AND a.status = 'open'

         AND a.start_time < ?
         AND a.end_time > ?"
    );

    $end = $details["end_time"];
    $start = $details["start_time"];

    $conflict->bind_param(
        "iss",
        $studentId,
        $end,
        $start
    );

    $conflict->execute();

    if ($conflict->get_result()->num_rows > 0) {
        rejectSchedule($db, "Conflicting reservation");
    }

    // Check the remaining room capacity.
    $capacity = $db->prepare(
        "SELECT COUNT(*) AS booked
         FROM reservations
         WHERE slot_id = ?
         AND status = 'booked'"
    );

    $capacity->bind_param("i", $slotId);
    $capacity->execute();

    $count = $capacity->get_result()->fetch_assoc();

    if ($count["booked"] >= $details["capacity"]) {
        rejectSchedule($db, "Room is full");
    }

    // Create the reservation.
    $insert = $db->prepare(
        "INSERT INTO reservations
         (student_id, slot_id, status)
         VALUES (?, ?, 'booked')

         ON DUPLICATE KEY UPDATE
         status = 'booked',
         created_at = CURRENT_TIMESTAMP"
    );

    $insert->bind_param(
        "ii",
        $studentId,
        $slotId
    );

    $insert->execute();

    $db->commit();
    $inTransaction = false;

    respond([
        "success" => true,
        "message" => "Reservation successful!"
    ]);

} catch (Throwable $error) {

    if ($inTransaction) {
        $db->rollback();
    }

    error_log($error->getMessage());

    respond([
        "success" => false,
        "message" => "Could not complete reservation"
    ], 500);
}