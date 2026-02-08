<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST");
header("Access-Control-Allow-Headers: Content-Type");
header("Content-Type: application/json");

include "db_connection.php";

if ($_SERVER["REQUEST_METHOD"] !== "POST") {
    echo json_encode(["status" => "error", "message" => "Invalid request method."]);
    exit;
}

$sitter_id = $_POST["sitter_id"] ?? "";
if ($sitter_id === "" || !is_numeric($sitter_id)) {
    echo json_encode(["status" => "error", "message" => "Missing sitter_id"]);
    exit;
}
$sitter_id = (int)$sitter_id;

$username   = trim((string)($_POST["username"] ?? ""));
$full_name  = trim((string)($_POST["full_name"] ?? ""));
$phone      = trim((string)($_POST["phone"] ?? ""));
$email      = trim((string)($_POST["email"] ?? ""));
$ic_number  = trim((string)($_POST["ic_number"] ?? ""));
$experience = trim((string)($_POST["experience"] ?? ""));

if ($username === "" || $email === "" || $full_name === "") {
    echo json_encode(["status" => "error", "message" => "Username, email, and full name are required."]);
    exit;
}

$conn->begin_transaction();

try {
    // 1) Get user_id + current username + existing file paths
    $sel = $conn->prepare("
        SELECT cs.user_id,
               u.username AS current_username,
               cs.certification_file AS current_cert,
               cs.profile_picture AS current_pic
        FROM cat_sitters cs
        JOIN users u ON u.id = cs.user_id
        WHERE cs.id = ?
        LIMIT 1
    ");
    if (!$sel) throw new Exception("Prepare failed: " . $conn->error);

    $sel->bind_param("i", $sitter_id);
    $sel->execute();
    $result = $sel->get_result();

    if (!$result || $result->num_rows === 0) {
        throw new Exception("Sitter not found.");
    }

    $row = $result->fetch_assoc();
    $user_id = (int)$row["user_id"];
    $current_username = (string)$row["current_username"];
    $current_cert = (string)($row["current_cert"] ?? "");
    $current_pic  = (string)($row["current_pic"] ?? "");

    $sel->close();

    // 2) Username uniqueness check (only if changed)
    if (strtolower($username) !== strtolower($current_username)) {
        $chk = $conn->prepare("SELECT id FROM users WHERE username = ? AND id <> ? LIMIT 1");
        if (!$chk) throw new Exception("Prepare failed: " . $conn->error);

        $chk->bind_param("si", $username, $user_id);
        $chk->execute();
        $chkRes = $chk->get_result();
        if ($chkRes && $chkRes->num_rows > 0) {
            $chk->close();
            throw new Exception("Username already taken. Please choose another.");
        }
        $chk->close();
    }

    // 3) Handle certification file upload (optional)
    $new_cert_path = $current_cert;

    if (!empty($_FILES["certification_file"]["name"])) {
        $targetDir = "uploads/certifications/";
        if (!is_dir($targetDir)) mkdir($targetDir, 0777, true);

        $safeName = time() . "_" . basename($_FILES["certification_file"]["name"]);
        $targetFile = $targetDir . $safeName;

        if (!move_uploaded_file($_FILES["certification_file"]["tmp_name"], $targetFile)) {
            throw new Exception("Failed to upload certification file.");
        }

        // Optional delete old file if exists
        if ($current_cert !== "" && file_exists($current_cert)) {
            @unlink($current_cert);
        }

        $new_cert_path = $targetFile;
    }

    // 4) Handle profile picture upload (optional)
    $new_pic_path = $current_pic;

    if (!empty($_FILES["profile_picture"]["name"])) {
        $dir = "uploads/profile_pics/";
        if (!is_dir($dir)) mkdir($dir, 0777, true);

        $ext = pathinfo($_FILES["profile_picture"]["name"], PATHINFO_EXTENSION);
        $ext = $ext ? strtolower($ext) : "jpg";

        $targetFile = $dir . "profile_user_" . $user_id . "_" . time() . "." . $ext;

        if (!move_uploaded_file($_FILES["profile_picture"]["tmp_name"], $targetFile)) {
            throw new Exception("Failed to upload profile picture.");
        }

        // Optional delete old picture if exists
        if ($current_pic !== "" && file_exists($current_pic)) {
            @unlink($current_pic);
        }

        $new_pic_path = $targetFile;
    }

    // 4b) Handle IC card images upload (optional) - stored as files (no DB change)
    $icDir = "uploads/ic_cards/";
    if (!is_dir($icDir)) mkdir($icDir, 0777, true);

    // IC Front
    if (!empty($_FILES["ic_front_image"]["name"])) {
        // ensure uploaded file is an image
        if (@getimagesize($_FILES["ic_front_image"]["tmp_name"]) === false) {
            throw new Exception("IC front must be an image.");
        }
        foreach (glob($icDir . "ic_front_sitter_" . $sitter_id . ".*") as $old) {
            @unlink($old);
        }
        $ext = pathinfo($_FILES["ic_front_image"]["name"], PATHINFO_EXTENSION);
        $ext = $ext ? strtolower($ext) : "jpg";
        $targetFile = $icDir . "ic_front_sitter_" . $sitter_id . "." . $ext;
        if (!move_uploaded_file($_FILES["ic_front_image"]["tmp_name"], $targetFile)) {
            throw new Exception("Failed to upload IC front image.");
        }
    }

    // IC Back
    if (!empty($_FILES["ic_back_image"]["name"])) {
        if (@getimagesize($_FILES["ic_back_image"]["tmp_name"]) === false) {
            throw new Exception("IC back must be an image.");
        }
        foreach (glob($icDir . "ic_back_sitter_" . $sitter_id . ".*") as $old) {
            @unlink($old);
        }
        $ext = pathinfo($_FILES["ic_back_image"]["name"], PATHINFO_EXTENSION);
        $ext = $ext ? strtolower($ext) : "jpg";
        $targetFile = $icDir . "ic_back_sitter_" . $sitter_id . "." . $ext;
        if (!move_uploaded_file($_FILES["ic_back_image"]["tmp_name"], $targetFile)) {
            throw new Exception("Failed to upload IC back image.");
        }
    }

    // 5) Update users table (username + email + phone)
    $updUser = $conn->prepare("UPDATE users SET username = ?, email = ?, phone = ? WHERE id = ?");
    if (!$updUser) throw new Exception("Prepare failed: " . $conn->error);

    $updUser->bind_param("sssi", $username, $email, $phone, $user_id);
    if (!$updUser->execute()) {
        throw new Exception("Failed to update users: " . $updUser->error);
    }
    $updUser->close();

    // 6) Update cat_sitters table (including new profile_picture column)
    $updSitter = $conn->prepare("
        UPDATE cat_sitters
        SET full_name = ?,
            phone = ?,
            email = ?,
            ic_number = ?,
            experience = ?,
            certification_file = ?,
            profile_picture = ?
        WHERE id = ?
    ");
    if (!$updSitter) throw new Exception("Prepare failed: " . $conn->error);

    $updSitter->bind_param(
        "sssssssi",
        $full_name,
        $phone,
        $email,
        $ic_number,
        $experience,
        $new_cert_path,
        $new_pic_path,
        $sitter_id
    );

    if (!$updSitter->execute()) {
        throw new Exception("Failed to update cat_sitters: " . $updSitter->error);
    }
    $updSitter->close();

    $conn->commit();

    echo json_encode([
        "status" => "success",
        "message" => "Profile updated successfully."
    ]);
} catch (Exception $e) {
    $conn->rollback();
    echo json_encode([
        "status" => "error",
        "message" => $e->getMessage()
    ]);
}

$conn->close();
?>
