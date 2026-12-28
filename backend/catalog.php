<?php

require_once __DIR__ . '/common.php';
require_once __DIR__ . '/session_helpers.php';

try {
    $db = connectDatabase();

    requireUser($db);

    $subjects = $db->query(
        "SELECT id, name FROM subjects ORDER BY name"
    )->fetch_all(MYSQLI_ASSOC);

    $rooms = $db->query(
        "SELECT id, name, capacity FROM rooms ORDER BY name"
    )->fetch_all(MYSQLI_ASSOC);

    respond([
        "success" => true,
        "subjects" => $subjects,
        "rooms" => $rooms
    ]);

} catch (Throwable $error) {
    error_log($error->getMessage());

    respond([
        "success" => false,
        "message" => "Could not load subjects and rooms"
    ], 500);
}