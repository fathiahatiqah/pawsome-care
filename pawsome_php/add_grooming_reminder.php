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

$cat_id = isset($data['cat_id']) ? intval($data['cat_id']) : 1;
$cat_name = $data['cat_name'] ?? '';
$reminder_type = $data['reminder_type'] ?? 'grooming';
$type = $data['type'] ?? '';
$reminder_date = $data['reminder_date'] ?? '';
$details = $data['details'] ?? '';
$notes = $data['notes'] ?? '';

if (trim($cat_name) === '' || trim($reminder_type) === '' || trim($type) === '' || trim($reminder_date) === '') {
    echo json_encode(["status" => "error", "message" => "Missing required fields."]);
    exit;
}

$sql = "INSERT INTO health_reminders
        (cat_id, cat_name, reminder_type, type, reminder_date, details, notes)
        VALUES (?, ?, ?, ?, ?, ?, ?)";

$stmt = $conn->prepare($sql);

if (!$stmt) {
    echo json_encode(["status" => "error", "message" => "Prepare failed: " . $conn->error]);
    exit;
}

$stmt->bind_param("issssss", $cat_id, $cat_name, $reminder_type, $type, $reminder_date, $details, $notes);

if ($stmt->execute()) {
    echo json_encode(["status" => "success", "message" => "Grooming reminder added successfully."]);
} else {
    echo json_encode(["status" => "error", "message" => "Database error: " . $stmt->error]);
}

$stmt->close();
$conn->close();
?>