<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");
error_reporting(0);
ini_set('display_errors', 0);

include 'db_connection.php';

$data = json_decode(file_get_contents("php://input"), true);

if (!$data) {
  echo json_encode(["status" => "error", "message" => "Invalid input"]);
  exit;
}

$id = isset($data['id']) ? intval($data['id']) : 0;
$cat_id = isset($data['cat_id']) ? intval($data['cat_id']) : 0;
$cat_name = $data['cat_name'] ?? '';
$vaccine_name = $data['vaccine'] ?? '';
$veterinary_name = $data['veterinary'] ?? '';
$vet_phone = $data['phone'] ?? '';
$address = $data['address'] ?? '';
$note = $data['note'] ?? '';
$receive_date = $data['receive_date'] ?? '';

if ($id <= 0 || $cat_id <= 0 || empty($vaccine_name) || empty($receive_date)) {
  echo json_encode(["status" => "error", "message" => "Missing required fields."]);
  exit;
}

$full_note = "Address: $address\nNote: $note";

$sql = "UPDATE health_reminders
        SET cat_id=?,
            cat_name=?,
            reminder_date=?,
            vaccine_name=?,
            veterinary_name=?,
            vet_phone_num=?,
            details=?,
            notes=?
        WHERE id=? AND reminder_type='vaccination'";

$stmt = $conn->prepare($sql);
if (!$stmt) {
  echo json_encode(["status" => "error", "message" => "Prepare failed: " . $conn->error]);
  exit;
}

$stmt->bind_param(
  "isssssssi",
  $cat_id,
  $cat_name,
  $receive_date,
  $vaccine_name,
  $veterinary_name,
  $vet_phone,
  $address,
  $full_note,
  $id
);

if ($stmt->execute()) {
  if ($stmt->affected_rows > 0) {
    echo json_encode(["status" => "success", "message" => "Vaccination reminder updated successfully"]);
  } else {
    echo json_encode(["status" => "success", "message" => "No changes made"]);
  }
} else {
  echo json_encode(["status" => "error", "message" => "Update failed: " . $stmt->error]);
}

$stmt->close();
$conn->close();
?>
