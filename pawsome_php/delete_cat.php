<?php
include 'db_connection.php';
header('Content-Type: application/json');

$id = $_POST['id'] ?? '';

if (empty($id)) {
    echo json_encode(['status' => 'error', 'message' => 'Missing cat ID']);
    exit;
}

$sql = "DELETE FROM cat_profiles WHERE id = ?";
$stmt = $conn->prepare($sql);
$stmt->bind_param('i', $id);

if ($stmt->execute()) {
    echo json_encode(['status' => 'success', 'message' => 'Cat deleted successfully']);
} else {
    echo json_encode(['status' => 'error', 'message' => 'Failed to delete cat']);
}

$stmt->close();
$conn->close();
?>
