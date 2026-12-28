<?php

require_once __DIR__ . '/common.php';
require_once __DIR__ . '/session_helpers.php';

try {
    $db = connectDatabase();

    $user = requireUser($db, ["tutor"]);
    $tutorId = $user["id"];

    $stmt = $db->prepare(
        "SELECT
         b.id,
         b.slot_id,
         b.status,
         u.full_name AS student_name,
         s.name AS subject_name,
         r.name AS room_name,
         a.start_time,
         a.end_time

         FROM reservations b

         JOIN availability_slots a
         ON b.slot_id = a.id

         JOIN users u
         ON b.student_id = u.id

         JOIN subjects s
         ON a.subject_id = s.id

         JOIN rooms r
         ON a.room_id = r.id

         WHERE a.tutor_id = ?

         ORDER BY a.start_time"
    );

    $stmt->bind_param("i", $tutorId);
    $stmt->execute();

    $bookings = $stmt->get_result()->fetch_all(
        MYSQLI_ASSOC
    );

    respond([
        "success" => true,
        "bookings" => $bookings
    ]);

} catch (Throwable $error) {

    error_log($error->getMessage());

    respond([
        "success" => false,
        "message" => "Could not retrieve booked sessions"
    ], 500);
}