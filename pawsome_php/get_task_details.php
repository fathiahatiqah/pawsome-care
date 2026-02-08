<?php
header("Content-Type: application/json");
include "db_connection.php";

$task_id = $_GET["task_id"] ?? "";

if (!$task_id) {
    echo json_encode(["status" => "error", "message" => "Missing task_id"]);
    exit;
}

$sql = "
    SELECT 
        ct.*,
        cats.cat_name
    FROM care_tasks ct
    JOIN cat_profiles cats ON cats.id = ct.cat_id
    WHERE ct.id = ?
    LIMIT 1
";

$stmt = $conn->prepare($sql);
$stmt->bind_param("i", $task_id);
$stmt->execute();
$result = $stmt->get_result();

if ($result->num_rows === 0) {
    echo json_encode(["status" => "error", "message" => "Task not found"]);
    exit;
}

$row = $result->fetch_assoc();

$row["tasks"]    = json_decode($row["tasks"], true)    ?? [];
$row["progress"] = json_decode($row["progress"] ?? "{}", true) ?? [];
$row["evidence"] = json_decode($row["evidence"] ?? "[]", true) ?? [];

echo json_encode(["status" => "success", "data" => $row]);

$stmt->close();
$conn->close();
