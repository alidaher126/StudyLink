<?php

require_once __DIR__ . '/common.php';
require_once __DIR__ . '/session_helpers.php';
require_once __DIR__ . '/schedule_helpers.php';

try {
    $db = connectDatabase();
    $user = requireUser($db, ["student"]);

    $studentId = $user["id"];

    $subjectId = positiveId(
        $_GET["subject_id"] ?? 0
    );

    $start = $_GET["start_time"] ?? "";
    $end = $_GET["end_time"] ?? "";

    if (!validDateTime($start) ||
        !validDateTime($end) ||
        $end <= $start) {

        respond([
            "success" => false,
            "message" => "Invalid search time"
        ], 400);
    }

    $stmt = $db->prepare(
        "SELECT
         a.id, a.start_time, a.end_time,
         s.name AS subject_name,
         u.full_name AS tutor_name,
         r.name AS room_name,
         r.capacity,

         CAST(r.capacity AS SIGNED) -
         (
            SELECT COUNT(*) FROM reservations b
            WHERE b.slot_id = a.id
            AND b.status = 'booked'
         ) AS remaining_capacity

         FROM availability_slots a
         JOIN subjects s ON a.subject_id = s.id
         JOIN users u ON a.tutor_id = u.id
         JOIN rooms r ON a.room_id = r.id

         WHERE a.status = 'open'
         AND a.start_time > UTC_TIMESTAMP()

         AND (? = 0 OR a.subject_id = ?)
         AND a.start_time >= ?
         AND a.end_time <= ?

         AND NOT EXISTS (
            SELECT 1
            FROM reservations b
            JOIN availability_slots other
            ON b.slot_id = other.id
            WHERE b.student_id = ?
            AND b.status = 'booked'
            AND other.status = 'open'
            AND other.start_time < a.end_time
            AND other.end_time > a.start_time
         )

         HAVING remaining_capacity > 0
         ORDER BY a.start_time"
    );

    $stmt->bind_param(
        "iissi",
        $subjectId,
        $subjectId,
        $start,
        $end,
        $studentId
    );

    $stmt->execute();

    $slots = $stmt->get_result()->fetch_all(
        MYSQLI_ASSOC
    );

    respond([
        "success" => true,
        "slots" => $slots
    ]);

} catch (Throwable $error) {

    error_log($error->getMessage());

    respond([
        "success" => false,
        "message" => "Could not retrieve available slots"
    ], 500);
}