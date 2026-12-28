<?php

require_once __DIR__ . '/common.php';
require_once __DIR__ . '/session_helpers.php';

try {
    if ($_SERVER["REQUEST_METHOD"] !== "POST") {
        respond(["success" => false], 405);
    }

    $db = connectDatabase();

    $token = bearerToken();
    $hash = hash("sha256", $token);

    $stmt = $db->prepare(
        "DELETE FROM sessions WHERE token_hash = ?"
    );

    $stmt->bind_param("s", $hash);
    $stmt->execute();

    respond([
        "success" => true,
        "message" => "Logged out successfully"
    ]);

} catch (Throwable $error) {
    error_log($error->getMessage());

    respond([
        "success" => false,
        "message" => "Logout failed"
    ], 500);
}