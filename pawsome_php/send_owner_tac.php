<?php
header("Content-Type: application/json");
include "db_connection.php";

// Gmail SMTP via PHPMailer (recommended for XAMPP/local).
// 1) Download PHPMailer: https://github.com/PHPMailer/PHPMailer
// 2) Copy these files into pawsome_php/PHPMailer/src/:
//    - Exception.php
//    - PHPMailer.php
//    - SMTP.php
// 3) Configure credentials in email_config.php (Gmail App Password).

$email = trim($_POST["email"] ?? "");
$purpose = "cat_owner_register";
$expiryMinutes = 10;

if ($email === "" || !filter_var($email, FILTER_VALIDATE_EMAIL)) {
    echo json_encode(["status" => "error", "message" => "Valid email is required"]);
    exit;
}

// Prevent TAC for already-registered email (registration only)
$chkUser = $conn->prepare("SELECT id FROM users WHERE email = ? LIMIT 1");
$chkUser->bind_param("s", $email);
$chkUser->execute();
$rUser = $chkUser->get_result();
if ($rUser && $rUser->num_rows > 0) {
    $chkUser->close();
    echo json_encode(["status" => "error", "message" => "Email already registered"]);
    exit;
}
$chkUser->close();

// Simple resend rate limit: 60 seconds
$chkTac = $conn->prepare("SELECT updated_at FROM email_tac WHERE email = ? AND purpose = ? LIMIT 1");
$chkTac->bind_param("ss", $email, $purpose);
$chkTac->execute();
$rTac = $chkTac->get_result();
if ($rTac && $row = $rTac->fetch_assoc()) {
    $updatedAt = strtotime($row["updated_at"]);
    if ($updatedAt && (time() - $updatedAt) < 60) {
        $chkTac->close();
        echo json_encode([
            "status" => "error",
            "message" => "Please wait before requesting a new TAC"
        ]);
        exit;
    }
}
$chkTac->close();

// Generate TAC (6 digits)
$tac = str_pad((string)random_int(0, 999999), 6, "0", STR_PAD_LEFT);
$tacHash = password_hash($tac, PASSWORD_BCRYPT);
$expiresAt = date("Y-m-d H:i:s", time() + ($expiryMinutes * 60));

// Store/Update TAC in DB first
$upsert = $conn->prepare("
    INSERT INTO email_tac (email, purpose, tac_hash, expires_at)
    VALUES (?, ?, ?, ?)
    ON DUPLICATE KEY UPDATE tac_hash = VALUES(tac_hash), expires_at = VALUES(expires_at)
");
if (!$upsert) {
    echo json_encode(["status" => "error", "message" => "Prepare failed: " . $conn->error]);
    exit;
}
$upsert->bind_param("ssss", $email, $purpose, $tacHash, $expiresAt);

if (!$upsert->execute()) {
    $upsert->close();
    echo json_encode(["status" => "error", "message" => "Database error: " . $upsert->error]);
    exit;
}
$upsert->close();

// ---- Send email using PHPMailer (Gmail SMTP) ----

$configPath = __DIR__ . "/email_config.php";
$phpmailerDir = __DIR__ . "/PHPMailer/src";

if (!file_exists($configPath)) {
    // Remove TAC to avoid blocking registration
    $del = $conn->prepare("DELETE FROM email_tac WHERE email = ? AND purpose = ?");
    if ($del) {
        $del->bind_param("ss", $email, $purpose);
        $del->execute();
        $del->close();
    }
    echo json_encode([
        "status" => "error",
        "message" => "Missing email_config.php. Please add it in pawsome_php folder."
    ]);
    exit;
}

if (!is_dir($phpmailerDir)
    || !file_exists($phpmailerDir . "/PHPMailer.php")
    || !file_exists($phpmailerDir . "/SMTP.php")
    || !file_exists($phpmailerDir . "/Exception.php")) {
    // Remove TAC to avoid blocking registration
    $del = $conn->prepare("DELETE FROM email_tac WHERE email = ? AND purpose = ?");
    if ($del) {
        $del->bind_param("ss", $email, $purpose);
        $del->execute();
        $del->close();
    }
    echo json_encode([
        "status" => "error",
        "message" => "PHPMailer not found. Please copy PHPMailer/src (PHPMailer.php, SMTP.php, Exception.php) into pawsome_php/PHPMailer/src/"
    ]);
    exit;
}

require_once $configPath;
require_once $phpmailerDir . "/Exception.php";
require_once $phpmailerDir . "/PHPMailer.php";
require_once $phpmailerDir . "/SMTP.php";

use PHPMailer\PHPMailer\PHPMailer;
use PHPMailer\PHPMailer\Exception;

try {
    if (!defined('GMAIL_SMTP_USER') || !defined('GMAIL_SMTP_APP_PASSWORD')) {
        throw new Exception("Missing GMAIL_SMTP_USER or GMAIL_SMTP_APP_PASSWORD in email_config.php");
    }
    $smtpUser = (string)GMAIL_SMTP_USER;
    $smtpPass = (string)GMAIL_SMTP_APP_PASSWORD;
    if (trim($smtpUser) === "" || trim($smtpPass) === "") {
        throw new Exception("Gmail SMTP credentials are empty. Please fill email_config.php");
    }

    $mail = new PHPMailer(true);
    $mail->isSMTP();
    $mail->Host = 'smtp.gmail.com';
    $mail->SMTPAuth = true;
    $mail->Username = $smtpUser;
    $mail->Password = $smtpPass;
    $mail->SMTPSecure = PHPMailer::ENCRYPTION_STARTTLS; // TLS
    $mail->Port = 587;

    $mail->CharSet = 'UTF-8';
    $mail->setFrom($smtpUser, 'Pawsome Care');
    $mail->addAddress($email);
    $mail->Subject = 'Pawsome Care TAC Verification';
    $mail->Body = "Your TAC code is: $tac\n\nThis code expires in $expiryMinutes minutes.\n\nIf this was not you, please ignore.";

    $mail->send();
} catch (Exception $e) {
    // If sending fails, remove the TAC so it doesn't block user
    $del = $conn->prepare("DELETE FROM email_tac WHERE email = ? AND purpose = ?");
    if ($del) {
        $del->bind_param("ss", $email, $purpose);
        $del->execute();
        $del->close();
    }

    echo json_encode([
        "status" => "error",
        "message" => "Failed to send TAC email: " . $e->getMessage()
    ]);
    exit;
}

echo json_encode([
    "status" => "success",
    "message" => "TAC sent successfully"
]);

$conn->close();
?>
