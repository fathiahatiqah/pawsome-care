<?php
header("Content-Type: application/json");
include 'db_connection.php';

// Get cat profile id
$cat_id = $_GET['cat_id'] ?? null;

if (!$cat_id) {
    echo json_encode(["status" => "error", "message" => "Cat ID is required"]);
    exit;
}

// Fetch cat profile details
$sql = "SELECT * FROM cat_profiles WHERE id = ?";

$stmt = $conn->prepare($sql);
$stmt->bind_param("i", $cat_id);
$stmt->execute();
$result = $stmt->get_result();

$cat_profile = $result->fetch_assoc();

echo json_encode(["status" => "success", "data" => $cat_profile]);

$stmt->close();
$conn->close();
?>
