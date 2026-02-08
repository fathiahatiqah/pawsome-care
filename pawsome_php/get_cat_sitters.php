<?php
header('Content-Type: application/json');
include 'db_connection.php';

$ownerId = $_GET['owner_id'] ?? '';

if (empty($ownerId)) {
    echo json_encode(['status' => 'error', 'message' => 'Missing owner ID']);
    exit;
}

$query = "
    SELECT 
        csa.id AS assignment_id,
        cs.id AS sitter_id,
        u.username,
        u.email,
        u.phone
    FROM cat_owner_sitter_assignment csa
    JOIN cat_sitters cs ON cs.id = csa.sitter_id
    JOIN users u ON u.id = cs.user_id
    WHERE csa.owner_id = ?
";

$stmt = $conn->prepare($query);
$stmt->bind_param("i", $ownerId);
$stmt->execute();
$result = $stmt->get_result();

$sitters = [];

while ($row = $result->fetch_assoc()) {
    $sitters[] = $row;
}

echo json_encode(['status' => 'success', 'data' => $sitters]);

$stmt->close();
$conn->close();
?>
