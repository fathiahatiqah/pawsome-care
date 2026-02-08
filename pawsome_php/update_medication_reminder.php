<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json");

include 'db_connection.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    echo json_encode(['status' => 'error', 'message' => 'Invalid request method.']);
    exit;
}

$data = json_decode(file_get_contents("php://input"), true);

$id = isset($data['id']) ? intval($data['id']) : 0;
$cat_id = isset($data['cat_id']) ? intval($data['cat_id']) : 0;

$drug_name = $data['drug_name'] ?? '';
$dosage = $data['dosage'] ?? '';
$unit = $data['unit'] ?? '';
$frequency = $data['frequency'] ?? '';
$side_effects = $data['side_effects'] ?? '';
$note = $data['note'] ?? '';
$start_date = $data['start_date'] ?? ''; // saved to reminder_date
$end_date = $data['end_date'] ?? '';     // not used in DB (no schema change)

if ($id <= 0 || $cat_id <= 0 || empty($drug_name) || empty($start_date)) {
    echo json_encode(['status' => 'error', 'message' => 'Required fields missing.']);
    exit;
}

$stmt = $conn->prepare("
    UPDATE health_reminders
    SET cat_id = ?,
        reminder_date = ?,
        details = ?,
        dosage = ?,
        unit = ?,
        frequency = ?,
        side_effects = ?,
        notes = ?
    WHERE id = ? AND reminder_type = 'medication'
");

$stmt->bind_param(
    "isssssssi",
    $cat_id,
    $start_date,
    $drug_name,
    $dosage,
    $unit,
    $frequency,
    $side_effects,
    $note,
    $id
);

if ($stmt->execute()) {
    echo json_encode(['status' => 'success', 'message' => 'Medication reminder updated successfully']);
} else {
    echo json_encode(['status' => 'error', 'message' => 'Database update failed: ' . $stmt->error]);
}

$stmt->close();
$conn->close();
?>
