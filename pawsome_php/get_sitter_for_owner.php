<?php
header("Content-Type: application/json");
include "db_connection.php";

$owner_id = $_GET['owner_id'] ?? 0;

$sql = "
    SELECT cs.user_id AS sitter_user_id
    FROM cat_owner_sitter_assignment csa
    JOIN cat_sitters cs ON cs.id = csa.sitter_id
    WHERE csa.owner_id = ?
    LIMIT 1
";
$stmt = $conn->prepare($sql);
$stmt->bind_param("i", $owner_id);
$stmt->execute();
$result = $stmt->get_result();

if ($result->num_rows > 0) {
    $row = $result->fetch_assoc();
    echo json_encode([
        "status" => "success",
        "sitter_id" => (int)$row['sitter_user_id']  // USERS.ID !!
    ]);
} else {
    echo json_encode([
        "status" => "error",
        "message" => "No sitter assigned"
    ]);
}

$stmt->close();
$conn->close();
?>
