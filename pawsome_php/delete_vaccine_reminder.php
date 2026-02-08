<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");
error_reporting(0);
ini_set('display_errors', 0);

include "db_connection.php";

$data = json_decode(file_get_contents("php://input"), true);
$id = isset($data["id"]) ? intval($data["id"]) : 0;

if ($id <= 0) {
  echo json_encode(["status"=>"error","message"=>"Missing reminder id"]);
  exit;
}

$sql = "DELETE FROM health_reminders WHERE id=? AND reminder_type='vaccination'";
$stmt = $conn->prepare($sql);

if (!$stmt) {
  echo json_encode(["status"=>"error","message"=>"Prepare failed: ".$conn->error]);
  exit;
}

$stmt->bind_param("i", $id);

if ($stmt->execute()) {
  if ($stmt->affected_rows > 0) {
    echo json_encode(["status"=>"success","message"=>"Vaccination reminder deleted"]);
  } else {
    echo json_encode(["status"=>"error","message"=>"No reminder deleted (not found)"]);
  }
} else {
  echo json_encode(["status"=>"error","message"=>"Delete failed: ".$stmt->error]);
}

$stmt->close();
$conn->close();
?>
