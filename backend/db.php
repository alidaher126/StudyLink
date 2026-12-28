<?php

function connectDatabase(): mysqli {
    mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);

    $connection = mysqli_init();

    $connection->ssl_set(null, null, null, null, null);

    $connection->real_connect(
        getenv("DB_HOST"),
        getenv("DB_USERNAME"),
        getenv("DB_PASSWORD"),
        getenv("DB_NAME"),
        (int) getenv("DB_PORT"),
        null,
        MYSQLI_CLIENT_SSL | MYSQLI_CLIENT_SSL_DONT_VERIFY_SERVER_CERT
    );

    $connection->set_charset("utf8mb4");

    return $connection;
}