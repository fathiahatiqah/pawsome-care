<?php
header("Content-Type: application/json");
include 'db_connection.php';

$sitter_id = $_GET['sitter_id'] ?? null;

if (!$sitter_id) {
    echo json_encode(["status" => "error", "message" => "Sitter ID is required"]);
    exit;
}

/*
    IMPORTANT JOIN FLOW:

    1. cat_owner_sitter_assignment.sitter_id 
        → references cat_sitters.id

    2. cat_owner_sitter_assignment.owner_id 
        → references users.id (cat owners)

    3. cat_profiles.owner_id 
        → references users.id (same cat owners)
*/

$sql = "
    SELECT 
        u.id AS owner_id,
        u.username AS owner_name,
        u.email AS owner_email,
        u.phone AS owner_phone,
        c.id AS cat_id,
        c.cat_name,
        c.breed,
        c.age,
        c.cat_image
    FROM cat_owner_sitter_assignment coa
    JOIN users u ON coa.owner_id = u.id
    JOIN cat_profiles c ON c.owner_id = u.id
    WHERE coa.sitter_id = ?
";

$stmt = $conn->prepare($sql);
$stmt->bind_param("i", $sitter_id);
$stmt->execute();
$result = $stmt->get_result();

$clients = [];
while ($row = $result->fetch_assoc()) {
    $clients[] = $row;
}

echo json_encode([
    "status" => "success",
    "data" => $clients
]);

$stmt->close();
$conn->close();
?>
