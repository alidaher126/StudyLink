<?php

function bearerToken() {
    $header = $_SERVER["HTTP_AUTHORIZATION"]
        ?? $_SERVER["REDIRECT_HTTP_AUTHORIZATION"]
        ?? "";

    if (!preg_match(
        '/^Bearer ([a-f0-9]{64})$/i',
        $header,
        $matches
    )) {
        respond([
            "success" => false,
            "message" => "Authentication required"
        ], 401);
    }

    return $matches[1];
}

function requireUser($db, $allowedRoles = []) {
    $token = bearerToken();
    $hash = hash("sha256", $token);

    $stmt = $db->prepare(
        "SELECT users.id, users.full_name,
         users.email, users.role
         FROM sessions
         JOIN users ON sessions.user_id = users.id
         WHERE sessions.token_hash = ?
         AND sessions.expires_at > UTC_TIMESTAMP()"
    );

    $stmt->bind_param("s", $hash);
    $stmt->execute();

    $user = $stmt->get_result()->fetch_assoc();

    if (!$user) {
        respond([
            "success" => false,
            "message" => "Session expired"
        ], 401);
    }

    if (!empty($allowedRoles) &&
        !in_array($user["role"], $allowedRoles, true)) {

        respond([
            "success" => false,
            "message" => "Access denied"
        ], 403);
    }

    return [
        "id" => (int) $user["id"],
        "name" => $user["full_name"],
        "email" => $user["email"],
        "role" => $user["role"]
    ];
}