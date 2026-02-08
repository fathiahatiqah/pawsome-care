<?php
header("Content-Type: application/json");
include "db_connection.php";

$owner_id = $_GET["owner_id"];

$sql = "SELECT * FROM cat_profiles WHERE owner_id=?";
$stmt = $conn->prepare($sql);
$stmt->bind_param("i", $owner_id);
$stmt->execute();

$result = $stmt->get_result();
$cats = [];

while ($row = $result->fetch_assoc()) {
    $cats[] = $row;
}

echo json_encode(["status" => "success", "data" => $cats]);
?>
