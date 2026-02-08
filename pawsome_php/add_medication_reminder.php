<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json");

include 'db_connection.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    echo json_encode(['status' => 'error', 'message' => 'Invalid request method.']);
    exit;
}

// Read JSON body
$data = json_decode(file_get_contents("php://input"), true);

$cat_id = $data['cat_id'] ?? 1; // Replace with actual cat_id when available
$drug_name = $data['drug_name'] ?? '';
$dosage = $data['dosage'] ?? '';
$unit = $data['unit'] ?? '';
$frequency = $data['frequency'] ?? '';
$side_effects = $data['side_effects'] ?? '';
$note = $data['note'] ?? '';
$start_date = $data['start_date'] ?? '';
$end_date = $data['end_date'] ?? '';

if (empty($drug_name) || empty($start_date)) {
    echo json_encode(['status' => 'error', 'message' => 'Required fields missing.']);
    exit;
}

$stmt = $conn->prepare("INSERT INTO health_reminders 
    (cat_id, reminder_type, reminder_date, details, dosage, unit, frequency, side_effects, notes) 
    VALUES (?, 'medication', ?, ?, ?, ?, ?, ?, ?)");
$stmt->bind_param("isssssss", $cat_id, $start_date, $drug_name, $dosage, $unit, $frequency, $side_effects, $note);

if ($stmt->execute()) {
    echo json_encode(['status' => 'success', 'message' => 'Medication reminder added successfully']);
} else {
    echo json_encode(['status' => 'error', 'message' => 'Database insert failed']);
}

$stmt->close();
$conn->close();
?>
