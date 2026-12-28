<?php

function readJson() {
    if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
        respond([
            "success" => false,
            "message" => "Method not allowed"
        ], 405);
    }

    $data = json_decode(
        file_get_contents('php://input'),
        true
    );

    if (!is_array($data)) {
        respond([
            "success" => false,
            "message" => "Invalid request"
        ], 400);
    }

    return $data;
}

function verifyCaptcha($db, $id, $answer, $purpose) {

    if (!is_string($id) || !is_string($answer)) {
        return false;
    }

    $db->begin_transaction();

    try {
        $stmt = $db->prepare(
            "SELECT answer_hash
             FROM captcha_challenges
             WHERE id = ?
             AND purpose = ?
             AND expires_at > UTC_TIMESTAMP()
             FOR UPDATE"
        );

        $stmt->bind_param("ss", $id, $purpose);
        $stmt->execute();

        $row = $stmt->get_result()->fetch_assoc();

        if ($row) {
            $delete = $db->prepare(
                "DELETE FROM captcha_challenges WHERE id = ?"
            );

            $delete->bind_param("s", $id);
            $delete->execute();
        }

        $db->commit();

        return $row && password_verify(
            strtoupper(trim($answer)),
            $row["answer_hash"]
        );

    } catch (Throwable $error) {
        $db->rollback();
        throw $error;
    }
}