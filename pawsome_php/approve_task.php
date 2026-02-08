<?php
header("Content-Type: application/json");
include "db_connection.php";

$task_id = $_POST["task_id"] ?? "";
$action  = $_POST["action"] ?? "";
$comment = $_POST["comment"] ?? "";

if (!$task_id || !$action) {
    echo json_encode(["status"=>"error","message"=>"Missing params"]);
    exit;
}

if ($action === "approve") {
    $sql = "
        UPDATE care_tasks 
        SET approval_status='approved'
        WHERE id=?
    ";
    $stmt = $conn->prepare($sql);
    $stmt->bind_param("i", $task_id);
}
elseif ($action === "reject") {
    $sql = "
        UPDATE care_tasks 
        SET 
            status='in_progress',
            approval_status=NULL,
            owner_comment=?
        WHERE id=?
    ";
    $stmt = $conn->prepare($sql);
    $stmt->bind_param("si", $comment, $task_id);
}
else {
    echo json_encode(["status"=>"error","message"=>"Invalid action"]);
    exit;
}

$stmt->execute();
echo json_encode(["status"=>"success"]);
