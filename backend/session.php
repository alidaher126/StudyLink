<?php

require_once __DIR__ . '/common.php';
require_once __DIR__ . '/session_helpers.php';

try {
    $db = connectDatabase();
    $user = requireUser($db);

    respond([
        "success" => true,
        "user" => $user
    ]);

} catch (Throwable $error) {
    error_log($error->getMessage());

    respond([
        "success" => false,
        "message" => "Server error"
    ], 500);
}