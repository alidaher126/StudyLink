<?php

require_once __DIR__ . '/common.php';

try {
    $purpose = $_GET['purpose'] ?? 'login';

    if (!in_array($purpose, ['login', 'register'], true)) {
        respond(["success" => false], 400);
    }

    $characters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    $answer = '';

    for ($i = 0; $i < 6; $i++) {
        $answer .= $characters[
            random_int(0, strlen($characters) - 1)
        ];
    }

    $id = bin2hex(random_bytes(32));
    $hash = password_hash($answer, PASSWORD_DEFAULT);

    $db = connectDatabase();

    $db->query(
        "DELETE FROM captcha_challenges
         WHERE expires_at <= UTC_TIMESTAMP()"
    );

    $stmt = $db->prepare(
        "INSERT INTO captcha_challenges
         (id, answer_hash, purpose, expires_at)
         VALUES (?, ?, ?, DATE_ADD(
             UTC_TIMESTAMP(), INTERVAL 5 MINUTE
         ))"
    );

    $stmt->bind_param("sss", $id, $hash, $purpose);
    $stmt->execute();

    $image = imagecreatetruecolor(160, 50);

    $background = imagecolorallocate($image, 240, 245, 247);
    $text = imagecolorallocate($image, 21, 94, 117);
    $noise = imagecolorallocate($image, 150, 170, 180);

    imagefill($image, 0, 0, $background);

    for ($i = 0; $i < 12; $i++) {
        imageline(
            $image,
            random_int(0, 159),
            random_int(0, 49),
            random_int(0, 159),
            random_int(0, 49),
            $noise
        );
    }

    for ($i = 0; $i < 6; $i++) {
        imagestring(
            $image,
            5,
            12 + ($i * 24),
            random_int(10, 25),
            $answer[$i],
            $text
        );
    }

    $image = imagescale($image, 320, 100);

    ob_start();
    imagepng($image);
    $imageData = ob_get_clean();

    imagedestroy($image);

    respond([
        "success" => true,
        "captcha_id" => $id,
        "image" => base64_encode($imageData)
    ]);

} catch (Throwable $error) {
    error_log($error->getMessage());

    respond([
        "success" => false,
        "message" => "Could not generate CAPTCHA"
    ], 500);
}