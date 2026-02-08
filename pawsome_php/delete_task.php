<?php
header("Content-Type: application/json");
include "db_connection.php";

if ($_SERVER["REQUEST_METHOD"] !== "POST") {
    echo json_encode(["status" => "error", "message" => "Invalid request"]);
    exit;
}

$task_id = $_POST["task_id"] ?? "";

if (!$task_id) {
    echo json_encode(["status" => "error", "message" => "Missing task_id"]);
    exit;
}

$sql = "DELETE FROM care_tasks WHERE id = ?";
$stmt = $conn->prepare($sql);
$stmt->bind_param("i", $task_id);

if ($stmt->execute()) {
    echo json_encode(["status" => "success", "message" => "Task deleted"]);
} else {
    echo json_encode(["status" => "error", "message" => "Delete failed: " . $conn->error]);
}

$stmt->close();
$conn->close();
