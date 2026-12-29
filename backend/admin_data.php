<?php

require_once __DIR__ . '/common.php';
require_once __DIR__ . '/session_helpers.php';

try {
    $db = connectDatabase();

    requireUser($db, ["admin"]);

    // Tutor directory.
    $tutors = $db->query(
        "SELECT u.id, u.full_name,

         COALESCE(
             GROUP_CONCAT(
                 DISTINCT s.name
                 ORDER BY s.name SEPARATOR ', '
             ), ''
         ) AS subjects

         FROM users u

         LEFT JOIN tutor_subjects ts
         ON u.id = ts.tutor_id

         LEFT JOIN subjects s
         ON ts.subject_id = s.id

         WHERE u.role = 'tutor'

         GROUP BY u.id, u.full_name
         ORDER BY u.full_name"
    )->fetch_all(MYSQLI_ASSOC);

    // Tutor availability.
    $slots = $db->query(
        "SELECT a.id, a.tutor_id,
         a.start_time, a.end_time, a.status,
         u.full_name AS tutor_name,
         s.name AS subject_name,
         r.name AS room_name,
         r.capacity,

         (
            SELECT COUNT(*)
            FROM reservations b
            WHERE b.slot_id = a.id
            AND b.status = 'booked'
         ) AS booked_count

         FROM availability_slots a

         JOIN users u ON a.tutor_id = u.id
         JOIN subjects s ON a.subject_id = s.id
         JOIN rooms r ON a.room_id = r.id

         ORDER BY a.start_time DESC"
    )->fetch_all(MYSQLI_ASSOC);

    // All reservations.
    $reservations = $db->query(
        "SELECT b.id, b.status,
         student.full_name AS student_name,
         tutor.full_name AS tutor_name,
         s.name AS subject_name,
         r.name AS room_name,
         a.start_time, a.end_time

         FROM reservations b

         JOIN availability_slots a
         ON b.slot_id = a.id

         JOIN users student
         ON b.student_id = student.id

         JOIN users tutor
         ON a.tutor_id = tutor.id

         JOIN subjects s
         ON a.subject_id = s.id

         JOIN rooms r
         ON a.room_id = r.id

         ORDER BY a.start_time DESC"
    )->fetch_all(MYSQLI_ASSOC);

    // Top-helper statistics.
    $topHelpers = $db->query(
        "SELECT u.id,
         u.full_name AS tutor_name,

         SUM(
             CASE WHEN b.status = 'booked'
             AND a.end_time <= UTC_TIMESTAMP()
             THEN 1 ELSE 0 END
         ) AS completed_count,

         SUM(
             CASE WHEN b.status = 'booked'
             AND a.end_time > UTC_TIMESTAMP()
             THEN 1 ELSE 0 END
         ) AS upcoming_count

         FROM users u

         LEFT JOIN availability_slots a
         ON u.id = a.tutor_id

         LEFT JOIN reservations b
         ON a.id = b.slot_id

         WHERE u.role = 'tutor'

         GROUP BY u.id, u.full_name

         ORDER BY completed_count DESC,
                  upcoming_count DESC"
    )->fetch_all(MYSQLI_ASSOC);

    respond([
        "success" => true,
        "tutors" => $tutors,
        "slots" => $slots,
        "reservations" => $reservations,
        "top_helpers" => $topHelpers
    ]);

} catch (Throwable $error) {

    error_log($error->getMessage());

    respond([
        "success" => false,
        "message" => "Could not load admin data"
    ], 500);
}