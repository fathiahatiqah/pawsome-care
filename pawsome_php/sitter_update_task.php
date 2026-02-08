<?php
header("Content-Type: application/json");
include "db_connection.php";

if ($_SERVER["REQUEST_METHOD"] !== "POST") {
    echo json_encode(["status" => "error", "message" => "Invalid request"]);
    exit;
}

$task_id     = $_POST["task_id"] ?? "";
$progressJs  = $_POST["progress"] ?? "{}";

// accept BOTH keys (note / sitter_note)
$sitterNote  = $_POST["note"] ?? ($_POST["sitter_note"] ?? "");

// allow explicit status from Flutter
$incomingStatus = $_POST["status"] ?? null;

if (!$task_id) {
    echo json_encode(["status" => "error", "message" => "Missing task_id"]);
    exit;
}

$task_id = (int)$task_id;

// Decode progress safely
$progressArr = json_decode($progressJs, true);
if (!is_array($progressArr)) {
    $progressArr = [];
}

/*
|--------------------------------------------------------------------------
| STATUS DECISION
|--------------------------------------------------------------------------
*/
if ($incomingStatus) {
    // TRUST Flutter (in_progress / completed)
    $newStatus = $incomingStatus;
} else {
    // Fallback: infer from progress
    $values = array_values($progressArr);
    $allFalse = !empty($values) && !in_array(true,  $values, true);
    $allTrue  = !empty($values) && !in_array(false, $values, true);

    if ($allTrue) {
        $newStatus = "completed";
    } elseif ($allFalse) {
        $newStatus = "pending";
    } else {
        $newStatus = "in_progress";
    }
}

// -------------------------------
// Get existing evidence
// -------------------------------
$sqlSelect = "SELECT evidence FROM care_tasks WHERE id = ? LIMIT 1";
$stmt = $conn->prepare($sqlSelect);
$stmt->bind_param("i", $task_id);
$stmt->execute();
$res = $stmt->get_result();

if ($res->num_rows === 0) {
    echo json_encode(["status" => "error", "message" => "Task not found"]);
    exit;
}

$row = $res->fetch_assoc();
$currentEvArr = json_decode($row["evidence"] ?? "[]", true);
if (!is_array($currentEvArr)) $currentEvArr = [];
$stmt->close();

// -------------------------------
// Handle uploaded images
// -------------------------------
$uploadDir = "uploads/";
if (!is_dir($uploadDir)) {
    @mkdir($uploadDir, 0777, true);
}

if (!empty($_FILES["evidence"]["name"][0])) {
    $fileCount = count($_FILES["evidence"]["name"]);
    for ($i = 0; $i < $fileCount; $i++) {
        $tmpName = $_FILES["evidence"]["tmp_name"][$i];
        $name    = basename($_FILES["evidence"]["name"][$i]);
        $target  = $uploadDir . time() . "_" . $name;

        if (move_uploaded_file($tmpName, $target)) {
            $currentEvArr[] = $target;
        }
    }
}

// -------------------------------
// Save updates
// -------------------------------
$newEvidenceJson = json_encode(array_values($currentEvArr));
$newProgressJson = json_encode($progressArr);

// ✅ IMPORTANT:
// If sitter re-completes a task after being rejected, owner must be able to approve again.
// So whenever status becomes 'completed', we reset approval_status back to 'waiting'.

$sqlUpdate = "
    UPDATE care_tasks
    SET progress = ?,
        evidence = ?,
        sitter_note = ?,
        status = ?,
        approval_status = CASE WHEN ? = 'completed' THEN 'waiting' ELSE approval_status END
    WHERE id = ?
";

$stmt = $conn->prepare($sqlUpdate);
if (!$stmt) {
    echo json_encode([
        "status" => "error",
        "message" => "Prepare failed: " . $conn->error
    ]);
    exit;
}

$stmt->bind_param(
    "sssssi",
    $newProgressJson,
    $newEvidenceJson,
    $sitterNote,
    $newStatus,
    $newStatus,
    $task_id
);

if ($stmt->execute()) {
    echo json_encode([
        "status" => "success",
        "message" => "Task updated",
        "new_status" => $newStatus
    ]);
} else {
    echo json_encode([
        "status" => "error",
        "message" => "DB error: " . $stmt->error
    ]);
}

$stmt->close();
$conn->close();
