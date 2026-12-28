<?php

require_once __DIR__ . '/common.php';
require_once __DIR__ . '/auth_helpers.php';

try {
    $data = readJson();

    $email = $data["email"] ?? "";
    $password = $data["password"] ?? "";
    $captchaId = $data["captcha_id"] ?? "";
    $captchaAnswer = $data["captcha_answer"] ?? "";

    if (!is_string($email) ||
        !is_string($password) ||
        !filter_var(trim($email), FILTER_VALIDATE_EMAIL) ||
        empty($password)) {

        respond([
            "success" => false,
            "message" => "Invalid email or password"
        ], 400);
    }

    $email = strtolower(trim($email));

    $db = connectDatabase();

    if (!verifyCaptcha(
        $db,
        $captchaId,
        $captchaAnswer,
        "login"
    )) {
        respond([
            "success" => false,
            "message" => "Invalid or expired CAPTCHA"
        ], 400);
    }

    $stmt = $db->prepare(
        "SELECT id, full_name, email, password_hash, role
         FROM users WHERE email = ?"
    );

    $stmt->bind_param("s", $email);
    $stmt->execute();

    $user = $stmt->get_result()->fetch_assoc();

    if (!$user ||
        !password_verify($password, $user["password_hash"])) {

        respond([
            "success" => false,
            "message" => "Invalid email or password"
        ], 401);
    }

    $token = bin2hex(random_bytes(32));
    $tokenHash = hash("sha256", $token);
    $userId = $user["id"];

    $session = $db->prepare(
        "INSERT INTO sessions
         (token_hash, user_id, expires_at)
         VALUES (?, ?, DATE_ADD(
             UTC_TIMESTAMP(), INTERVAL 24 HOUR
         ))"
    );

    $session->bind_param("si", $tokenHash, $userId);
    $session->execute();

    respond([
        "success" => true,
        "message" => "Login successful",
        "token" => $token,
        "user" => [
            "id" => $user["id"],
            "name" => $user["full_name"],
            "email" => $user["email"],
            "role" => $user["role"]
        ]
    ]);

} catch (Throwable $error) {

    error_log($error->getMessage());

    respond([
        "success" => false,
        "message" => "Server error"
    ], 500);
}