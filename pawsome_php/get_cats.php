<?php
include 'db_connection.php';
header('Content-Type: application/json');

// Optional: filter by owner_id
$owner_id = $_GET['owner_id'] ?? '';

if ($owner_id !== '' && is_numeric($owner_id)) {
    $stmt = $conn->prepare("SELECT * FROM cat_profiles WHERE owner_id = ? ORDER BY id DESC");
    $owner_id_int = (int)$owner_id;
    $stmt->bind_param("i", $owner_id_int);
    $stmt->execute();
    $result = $stmt->get_result();
} else {
    $result = $conn->query("SELECT * FROM cat_profiles ORDER BY id DESC");
}

$cats = [];
if ($result) {
    while ($row = $result->fetch_assoc()) {
        $cats[] = $row;
    }
}

echo json_encode($cats);

if (isset($stmt) && $stmt) $stmt->close();
$conn->close();
?>
