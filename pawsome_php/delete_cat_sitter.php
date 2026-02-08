<?php
header('Content-Type: application/json');
include 'db_connection.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    echo json_encode(['status' => 'error', 'message' => 'Invalid request']);
    exit;
}

$assignment_id = $_POST['assignment_id'] ?? '';

if (empty($assignment_id)) {
    echo json_encode(['status' => 'error', 'message' => 'Missing assignment ID']);
    exit;
}

$stmt = $conn->prepare("DELETE FROM cat_owner_sitter_assignment WHERE id = ?");
$stmt->bind_param("i", $assignment_id);

if ($stmt->execute()) {
    echo json_encode(['status' => 'success', 'message' => 'Cat sitter removed']);
} else {
    echo json_encode(['status' => 'error', 'message' => 'Delete failed']);
}

$stmt->close();
$conn->close();
?>
