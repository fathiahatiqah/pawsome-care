<?php
header("Content-Type: application/json");
include "db_connection.php";

$owner_id = $_GET["owner_id"] ?? "";

if ($owner_id === "" || !is_numeric($owner_id)) {
    echo json_encode(["status" => "error", "message" => "Valid owner_id is required"]);
    exit;
}

$owner_id = (int)$owner_id;

$stmt = $conn->prepare("\n    SELECT id, email, full_name, address, phone, profile_image\n    FROM users\n    WHERE id = ?\n    LIMIT 1\n");

if (!$stmt) {
    echo json_encode(["status" => "error", "message" => "Prepare failed: " . $conn->error]);
    exit;
}

$stmt->bind_param("i", $owner_id);
$stmt->execute();
$res = $stmt->get_result();

if (!$res || $res->num_rows === 0) {
    $stmt->close();
    $conn->close();
    echo json_encode(["status" => "error", "message" => "Owner not found"]);
    exit;
}

$row = $res->fetch_assoc();

echo json_encode([
    "status" => "success",
    "data" => [
        "id" => (int)($row["id"] ?? 0),
        "email" => $row["email"] ?? "",
        "full_name" => $row["full_name"] ?? "",
        "address" => $row["address"] ?? "",
        "phone" => $row["phone"] ?? "",
        "profile_image" => $row["profile_image"] ?? "",
    ],
]);

$stmt->close();
$conn->close();
?>
