<?php
header("Content-Type: application/json");
include 'db_connection.php';

$data = json_decode(file_get_contents("php://input"), true);

if (!$data) {
    echo json_encode(["status" => "error", "message" => "Invalid input"]);
    exit;
}

$cat_id = $data['cat_id'] ?? 1;
$cat_name = $data['cat_name'] ?? '';
$vaccine_name = $data['vaccine'] ?? '';
$veterinary_name = $data['veterinary'] ?? '';
$vet_phone = $data['phone'] ?? '';
$address = $data['address'] ?? '';
$note = $data['note'] ?? '';
$receive_date = $data['receive_date'] ?? '';

if (empty($vaccine_name) || empty($receive_date)) {
    echo json_encode(["status" => "error", "message" => "Missing required fields."]);
    exit;
}

$full_note = "Address: $address\nNote: $note";

$sql = "INSERT INTO health_reminders 
        (cat_id, cat_name, reminder_type, reminder_date, vaccine_name, veterinary_name, vet_phone_num, details, notes)
        VALUES (?, ?, 'vaccination', ?, ?, ?, ?, ?, ?)";

$stmt = $conn->prepare($sql);
$stmt->bind_param(
    "isssssss",
    $cat_id,
    $cat_name,
    $receive_date,
    $vaccine_name,
    $veterinary_name,
    $vet_phone,
    $address,
    $full_note
);

if ($stmt->execute()) {
    echo json_encode(["status" => "success", "message" => "Vaccination reminder added successfully"]);
} else {
    echo json_encode(["status" => "error", "message" => $stmt->error]);
}

$stmt->close();
$conn->close();
?>
