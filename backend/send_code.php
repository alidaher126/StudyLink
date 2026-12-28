<?php

require_once __DIR__ . '/common.php';
require_once __DIR__ . '/auth_helpers.php';
require_once __DIR__ . '/mailer.php';

try {
    $data = readJson();

    $email = $data["email"] ?? "";
    $captchaId = $data["captcha_id"] ?? "";
    $captchaAnswer = $data["captcha_answer"] ?? "";

    if (!is_string($email) ||
        !filter_var(trim($email), FILTER_VALIDATE_EMAIL) ||
        strlen(trim($email)) > 254) {

        respond([
            "success" => false,
            "message" => "Enter a valid email"
        ], 400);
    }

    $email = strtolower(trim($email));

    $db = connectDatabase();

    if (!verifyCaptcha(
        $db,
        $captchaId,
        $captchaAnswer,
        "register"
    )) {
        respond([
            "success" => false,
            "message" => "Invalid or expired CAPTCHA"
        ], 400);
    }

    $check = $db->prepare(
        "SELECT id FROM users WHERE email = ?"
    );

    $check->bind_param("s", $email);
    $check->execute();

    if ($check->get_result()->num_rows > 0) {
        respond([
            "success" => false,
            "message" => "Email already registered"
        ], 409);
    }

    $code = random_int(100000, 999999);
    $hash = password_hash((string) $code, PASSWORD_DEFAULT);

    $stmt = $db->prepare(
        "INSERT INTO email_verifications
         (email, code_hash, expires_at, attempts)
         VALUES (?, ?, DATE_ADD(
             UTC_TIMESTAMP(), INTERVAL 10 MINUTE
         ), 0)

         ON DUPLICATE KEY UPDATE

         code_hash = IF(
             expires_at <= DATE_ADD(
                 UTC_TIMESTAMP(), INTERVAL 9 MINUTE
             ),
             VALUES(code_hash),
             code_hash
         ),

         attempts = IF(
             expires_at <= DATE_ADD(
                 UTC_TIMESTAMP(), INTERVAL 9 MINUTE
             ),
             0,
             attempts
         ),

         expires_at = IF(
             expires_at <= DATE_ADD(
                 UTC_TIMESTAMP(), INTERVAL 9 MINUTE
             ),
             VALUES(expires_at),
             expires_at
         )"
    );

    $stmt->bind_param("ss", $email, $hash);
    $stmt->execute();

    if ($stmt->affected_rows === 0) {
        respond([
            "success" => false,
            "message" => "Wait 60 seconds before requesting another code"
        ], 429);
    }

    try {
        sendVerificationEmail($email, $code);
    } catch (Throwable $error) {
        $delete = $db->prepare(
            "DELETE FROM email_verifications
             WHERE email = ? AND code_hash = ?"
        );

        $delete->bind_param("ss", $email, $hash);
        $delete->execute();

        throw $error;
    }

    respond([
        "success" => true,
        "message" => "Verification code sent"
    ]);

} catch (Throwable $error) {

    error_log($error->getMessage());

    respond([
        "success" => false,
        "message" => "Could not send verification email"
    ], 500);
}