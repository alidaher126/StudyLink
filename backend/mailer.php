<?php

function sendVerificationEmail($email, $code) {
    $apiKey = getenv("BREVO_API_KEY");
    $senderEmail = getenv("BREVO_SENDER_EMAIL");

    if (!$apiKey || !$senderEmail) {
        throw new Exception("Email service not configured");
    }

    $data = [
        "sender" => [
            "name" => "StudyLink",
            "email" => $senderEmail
        ],
        "to" => [
            ["email" => $email]
        ],
        "subject" => "StudyLink - Email Verification",
        "htmlContent" =>
            "<h2>Welcome to StudyLink!</h2>
             <p>Your verification code is:</p>
             <h1>$code</h1>
             <p>This code expires in 10 minutes.</p>"
    ];

    $curl = curl_init(
        "https://api.brevo.com/v3/smtp/email"
    );

    curl_setopt_array($curl, [
        CURLOPT_POST => true,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_TIMEOUT => 20,
        CURLOPT_HTTPHEADER => [
            "accept: application/json",
            "content-type: application/json",
            "api-key: " . $apiKey
        ],
        CURLOPT_POSTFIELDS => json_encode($data)
    ]);

    $response = curl_exec($curl);

    $status = curl_getinfo(
        $curl,
        CURLINFO_HTTP_CODE
    );

    curl_close($curl);

    if ($response === false ||
        $status < 200 ||
        $status >= 300) {
        throw new Exception(
            "Email delivery failed: HTTP " . $status
        );
    }
}