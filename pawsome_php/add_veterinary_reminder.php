<?php
header('Content-Type: application/json');
include 'db_connection.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $cat_name = $_POST['cat_name'] ?? '';
    $type = $_POST['type'] ?? '';
    $veterinary_name = $_POST['veterinary_name'] ?? '';
    $vet_phone_num = $_POST['vet_phone_num'] ?? '';
    $details = $_POST['details'] ?? '';
    $notes = $_POST['notes'] ?? '';
    $reminder_type = 'veterinary';
    $reminder_date = $_POST['reminder_date'] ?? '';

    if (!$cat_name || !$type || !$veterinary_name) {
        echo json_encode(['status' => 'error', 'message' => 'Missing required fields']);
        exit;
    }

    $stmt = $conn->prepare("INSERT INTO health_reminders (cat_name, type, veterinary_name, vet_phone_num, details, notes, reminder_type, reminder_date)
                            VALUES (?, ?, ?, ?, ?, ?, ?, ?)");
    $stmt->bind_param("ssssssss", $cat_name, $type, $veterinary_name, $vet_phone_num, $details, $notes, $reminder_type, $reminder_date);

    if ($stmt->execute()) {
        echo json_encode(['status' => 'success']);
    } else {
        echo json_encode(['status' => 'error', 'message' => $stmt->error]);
    }

    $stmt->close();
    $conn->close();
} else {
    echo json_encode(['status' => 'error', 'message' => 'Invalid request method']);
}
?>
