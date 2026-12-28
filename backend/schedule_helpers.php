<?php

function lockSchedule($db) {
    $result = $db->query(
        "SELECT id FROM rooms ORDER BY id FOR UPDATE"
    );

    $result->free();
}

function positiveId($value) {
    return filter_var(
        $value,
        FILTER_VALIDATE_INT,
        ["options" => ["min_range" => 1]]
    ) ?: 0;
}

function validDateTime($value) {
    if (!is_string($value)) {
        return false;
    }

    $date = DateTimeImmutable::createFromFormat(
        '!Y-m-d H:i:s',
        $value,
        new DateTimeZone('UTC')
    );

    return $date &&
        $date->format('Y-m-d H:i:s') === $value;
}

function rejectSchedule($db, $message, $status = 400) {
    $db->rollback();

    respond([
        "success" => false,
        "message" => $message
    ], $status);
}