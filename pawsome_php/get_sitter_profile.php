<?php
header("Content-Type: application/json");
include "db_connection.php";

$user_id = $_GET["user_id"] ?? "";

$sql = "SELECT id FROM cat_sitters WHERE user_id = ?";
$stmt = $conn->prepare($sql);
$stmt->bind_param("i", $user_id);
$stmt->execute();
$res = $stmt->get_result();

if ($res->num_rows == 0) {
    echo json_encode(["status" => "error", "message" => "No sitter profile"]);
    exit;
}

$row = $res->fetch_assoc();
echo json_encode(["status"=>"success","sitter_profile_id"=>$row["id"]]);
