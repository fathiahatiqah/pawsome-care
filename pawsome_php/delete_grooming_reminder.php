<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");

include 'db_connection.php';

// Accept JSON or form-data
$data = json_decode(file_get_contents("php://input"), true);
if (!$data || !is_array($data)) {
    $data = $_POST;
}

$id = isset($data['id']) ? intval($data['id']) : 0;

if ($id <= 0) {
    echo json_encode(["status" => "error", "message" => "Missing reminder id."]);
    exit;
}

$sql = "DELETE FROM health_reminders WHERE id = ? AND reminder_type = 'grooming'";
$stmt = $conn->prepare($sql);

if (!$stmt) {
    echo json_encode(["status" => "error", "message" => "Prepare failed: " . $conn->error]);
    exit;
}

$stmt->bind_param("i", $id);

if ($stmt->execute()) {
    if ($stmt->affected_rows > 0) {
        echo json_encode(["status" => "success", "message" => "Grooming reminder deleted successfully"]);
    } else {
        echo json_encode(["status" => "error", "message" => "No reminder deleted (not found)"]);
    }
} else {
    echo json_encode(["status" => "error", "message" => "Delete failed: " . $stmt->error]);
}

$stmt->close();
$conn->close();
?>