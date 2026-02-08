<?php
header("Content-Type: application/json");
include "db_connection.php";

if ($_SERVER["REQUEST_METHOD"] !== "POST") {
  echo json_encode(["status"=>"error","message"=>"Invalid request"]);
  exit;
}

$task_id = $_POST["task_id"] ?? "";
$decision = strtolower(trim($_POST["decision"] ?? ""));

if (!$task_id || ($decision !== "approved" && $decision !== "rejected")) {
  echo json_encode(["status"=>"error","message"=>"Missing or invalid inputs"]);
  exit;
}

// Update approval_status only (task already completed by sitter_update_task.php)
$stmt = $conn->prepare("UPDATE care_tasks SET approval_status = ? WHERE id = ?");
$stmt->bind_param("si", $decision, $task_id);

if ($stmt->execute()) {
  echo json_encode(["status"=>"success","message"=>"Task updated"]);
} else {
  echo json_encode(["status"=>"error","message"=>"DB error: ".$conn->error]);
}

$stmt->close();
$conn->close();
?>
