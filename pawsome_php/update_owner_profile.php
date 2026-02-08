<?php
header("Content-Type: application/json");
include "db_connection.php";

$owner_id  = $_POST["owner_id"] ?? "";
$full_name = trim($_POST["full_name"] ?? "");
$address   = trim($_POST["address"] ?? "");
$phone     = trim($_POST["phone"] ?? "");

if ($owner_id === "" || !is_numeric($owner_id)) {
    echo json_encode(["status" => "error", "message" => "Valid owner_id is required"]);
    exit;
}

$owner_id = (int)$owner_id;

// Optional image upload (stored in /pawsome_care/uploads)
$newImageName = null;

if (!empty($_FILES["profile_image"]["name"])) {
    $targetDir = "../uploads/";
    if (!is_dir($targetDir)) {
        mkdir($targetDir, 0777, true);
    }

    $ext = pathinfo($_FILES["profile_image"]["name"], PATHINFO_EXTENSION);
    $ext = $ext ? strtolower($ext) : "jpg";
    $newImageName = "owner_" . $owner_id . "_" . time() . "." . $ext;

    $targetPath = $targetDir . $newImageName;
    if (!move_uploaded_file($_FILES["profile_image"]["tmp_name"], $targetPath)) {
        echo json_encode(["status" => "error", "message" => "Failed to upload profile image"]);
        exit;
    }
}

// Build update query (image is optional)
if ($newImageName !== null) {
    $stmt = $conn->prepare("\n        UPDATE users\n        SET full_name = ?, address = ?, phone = ?, profile_image = ?\n        WHERE id = ?\n    ");
    if (!$stmt) {
        echo json_encode(["status" => "error", "message" => "Prepare failed: " . $conn->error]);
        exit;
    }
    $stmt->bind_param("ssssi", $full_name, $address, $phone, $newImageName, $owner_id);
} else {
    $stmt = $conn->prepare("\n        UPDATE users\n        SET full_name = ?, address = ?, phone = ?\n        WHERE id = ?\n    ");
    if (!$stmt) {
        echo json_encode(["status" => "error", "message" => "Prepare failed: " . $conn->error]);
        exit;
    }
    $stmt->bind_param("sssi", $full_name, $address, $phone, $owner_id);
}

if ($stmt->execute()) {
    echo json_encode(["status" => "success", "message" => "Profile updated"]);
} else {
    echo json_encode(["status" => "error", "message" => "Update failed: " . $stmt->error]);
}

$stmt->close();
$conn->close();
?>
