<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");

include 'db_connection.php';

// Accept JSON or form-data
$data = json_decode(file_get_contents("php://input"), true);
if (!$data || !is_array($data)) {
    $data = $_POST;
}

if (!$data) {
    echo json_encode(["status" => "error", "message" => "Invalid input"]);
    exit;
}

$id = isset($data['id']) ? intval($data['id']) : 0;
$cat_id = isset($data['cat_id']) ? intval($data['cat_id']) : 1;
$cat_name = $data['cat_name'] ?? '';
$type = $data['type'] ?? '';
$reminder_date = $data['reminder_date'] ?? '';
$details = $data['details'] ?? '';
$notes = $data['notes'] ?? '';

if ($id <= 0 || trim($cat_name) === '' || trim($type) === '' || trim($reminder_date) === '') {
    echo json_encode(["status" => "error", "message" => "Missing required fields."]);
    exit;
}

$sql = "UPDATE health_reminders
        SET cat_id = ?,
            cat_name = ?,
            type = ?,
            reminder_date = ?,
            details = ?,
            notes = ?
        WHERE id = ? AND reminder_type = 'grooming'";

$stmt = $conn->prepare($sql);

if (!$stmt) {
    echo json_encode(["status" => "error", "message" => "Prepare failed: " . $conn->error]);
    exit;
}

$stmt->bind_param("isssssi", $cat_id, $cat_name, $type, $reminder_date, $details, $notes, $id);

if ($stmt->execute()) {
    echo json_encode(["status" => "success", "message" => "Grooming reminder updated successfully."]);
} else {
    echo json_encode(["status" => "error", "message" => "Update failed: " . $stmt->error]);
}

$stmt->close();
$conn->close();
?>