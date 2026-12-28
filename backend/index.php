<?php

header('Content-Type: application/json');

require_once 'db.php';

try {
    $connection = connectDatabase();

    $result = $connection->query(
        "SELECT COUNT(*) AS total FROM subjects"
    );

    $row = $result->fetch_assoc();

    echo json_encode([
        "success" => true,
        "message" => "StudyLink API is running",
        "database" => "Connected",
        "subjects" => (int) $row["total"]
    ]);

} catch (Throwable $error) {

    error_log($error->getMessage());
    http_response_code(500);

    echo json_encode([
        "success" => false,
        "message" => "Database connection failed"
    ]);
}