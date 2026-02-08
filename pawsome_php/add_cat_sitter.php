<?php
header('Content-Type: application/json');
include 'db_connection.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    echo json_encode(['status' => 'error', 'message' => 'Invalid request']);
    exit;
}

$ownerId  = $_POST['owner_id'] ?? '';
$sitterId = $_POST['sitter_id'] ?? ''; // sitterId here is cat_sitters.id

if (empty($ownerId) || empty($sitterId)) {
    echo json_encode(['status' => 'error', 'message' => 'Missing required fields']);
    exit;
}

// Check if assignment already exists
$check = $conn->prepare("
    SELECT id FROM cat_owner_sitter_assignment 
    WHERE owner_id = ? AND sitter_id = ?
");
$check->bind_param("ii", $ownerId, $sitterId);
$check->execute();
$checkResult = $check->get_result();

if ($checkResult->num_rows > 0) {
    echo json_encode(['status' => 'error', 'message' => 'Sitter already assigned']);
    exit;
}

// Insert assignment
$stmt = $conn->prepare("
    INSERT INTO cat_owner_sitter_assignment (owner_id, sitter_id) 
    VALUES (?, ?)
");
$stmt->bind_param("ii", $ownerId, $sitterId);

if ($stmt->execute()) {
    echo json_encode(['status' => 'success', 'message' => 'Sitter added']);
} else {
    echo json_encode(['status' => 'error', 'message' => 'Insert failed: ' . $stmt->error]);
}

$stmt->close();
$conn->close();
?>
