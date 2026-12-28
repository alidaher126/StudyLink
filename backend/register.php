<?php

require_once __DIR__ . '/common.php';
require_once __DIR__ . '/auth_helpers.php';

$inTransaction = false;

try {
    $data = readJson();

    $name = $data["full_name"] ?? "";
    $email = $data["email"] ?? "";
    $password = $data["password"] ?? "";
    $role = $data["role"] ?? "";
    $code = $data["code"] ?? "";

    if (!is_string($name) ||
        !is_string($email) ||
        !is_string($password) ||
        !is_string($code) ||
        empty(trim($name)) ||
        strlen(trim($name)) > 100 ||
        !filter_var(trim($email), FILTER_VALIDATE_EMAIL) ||
        strlen(trim($email)) > 254 ||
        strlen($password) < 8 ||
        strlen($password) > 72 ||
        !in_array($role, ["student", "tutor"], true) ||
        !preg_match('/^\d{6}$/D', $code)) {

        respond([
            "success" => false,
            "message" => "Invalid registration details"
        ], 400);
    }

    $name = trim($name);
    $email = strtolower(trim($email));

    $db = connectDatabase();

    $db->begin_transaction();
    $inTransaction = true;

    $stmt = $db->prepare(
        "SELECT code_hash, attempts,
         expires_at > UTC_TIMESTAMP() AS valid
         FROM email_verifications
         WHERE email = ?
         FOR UPDATE"
    );

    $stmt->bind_param("s", $email);
    $stmt->execute();

    $verification = $stmt->get_result()->fetch_assoc();

    if (!$verification ||
        !$verification["valid"] ||
        $verification["attempts"] >= 5) {

        $db->rollback();
        $inTransaction = false;

        respond([
            "success" => false,
            "message" => "Code expired or too many attempts"
        ], 400);
    }

    if (!password_verify(
        $code,
        $verification["code_hash"]
    )) {
        $update = $db->prepare(
            "UPDATE email_verifications
             SET attempts = attempts + 1
             WHERE email = ?"
        );

        $update->bind_param("s", $email);
        $update->execute();

        $db->commit();
        $inTransaction = false;

        respond([
            "success" => false,
            "message" => "Incorrect verification code"
        ], 400);
    }

    $passwordHash = password_hash(
        $password,
        PASSWORD_DEFAULT
    );

    $insert = $db->prepare(
        "INSERT INTO users
         (full_name, email, password_hash, role,
          email_verified_at)
         VALUES (?, ?, ?, ?, UTC_TIMESTAMP())"
    );

    $insert->bind_param(
        "ssss",
        $name,
        $email,
        $passwordHash,
        $role
    );

    $insert->execute();

    $delete = $db->prepare(
        "DELETE FROM email_verifications
         WHERE email = ?"
    );

    $delete->bind_param("s", $email);
    $delete->execute();

    $db->commit();
    $inTransaction = false;

    respond([
        "success" => true,
        "message" => "Account created successfully"
    ]);

} catch (Throwable $error) {

    if ($inTransaction) {
        $db->rollback();
    }

    if ($error instanceof mysqli_sql_exception &&
        $error->getCode() == 1062) {

        respond([
            "success" => false,
            "message" => "Email already registered"
        ], 409);
    }

    error_log($error->getMessage());

    respond([
        "success" => false,
        "message" => "Registration failed"
    ], 500);
}