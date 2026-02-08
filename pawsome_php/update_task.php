<?php
header("Content-Type: application/json");
include "db_connection.php";

if ($_SERVER["REQUEST_METHOD"] !== "POST") {
    echo json_encode(["status" => "error", "message" => "Invalid request method"]);
    exit;
}

$task_id   = $_POST["task_id"] ?? "";
$owner_id  = $_POST["owner_id"] ?? "";
// care_tasks.sitter_id has FK -> users.id
// Accept sitter_user_id (preferred) or sitter_id (legacy).
$sitter_user_id = $_POST["sitter_user_id"] ?? ($_POST["sitter_id"] ?? "");
$cat_id    = $_POST["cat_id"] ?? "";
$tasksJson = $_POST["tasks"] ?? "[]";
$date      = $_POST["date"] ?? null;
$time      = $_POST["time"] ?? null;
$address   = $_POST["address"] ?? "";
$note      = $_POST["note"] ?? "";

if (!$task_id || !$owner_id || !$sitter_user_id || !$cat_id || !$address) {
    echo json_encode(["status" => "error", "message" => "Missing required fields"]);
    exit;
}

$task_id   = (int)$task_id;
$owner_id  = (int)$owner_id;
$cat_id    = (int)$cat_id;

// Resolve sitter id to users.id (FK target)
$sitter_user_id = trim((string)$sitter_user_id);
if (!ctype_digit($sitter_user_id)) {
    echo json_encode(["status" => "error", "message" => "Invalid sitter id"]);
    exit;
}
$sitterIdForTasks = (int)$sitter_user_id;

// If not a users.id, treat it as legacy cat_sitters.id and map -> user_id
$chk = $conn->prepare("SELECT id FROM users WHERE id = ? LIMIT 1");
$chk->bind_param("i", $sitterIdForTasks);
$chk->execute();
$chkRes = $chk->get_result();
$chk->close();

if (!$chkRes || $chkRes->num_rows === 0) {
    $map = $conn->prepare("SELECT user_id FROM cat_sitters WHERE id = ? LIMIT 1");
    $map->bind_param("i", $sitterIdForTasks);
    $map->execute();
    $mapRes = $map->get_result();
    $map->close();

    if (!$mapRes || $mapRes->num_rows === 0) {
        echo json_encode(["status" => "error", "message" => "Invalid sitter"]);
        exit;
    }
    $row = $mapRes->fetch_assoc();
    $sitterIdForTasks = (int)$row["user_id"];
}

// Ensure sitter profile exists
$prof = $conn->prepare("SELECT id FROM cat_sitters WHERE user_id = ? LIMIT 1");
$prof->bind_param("i", $sitterIdForTasks);
$prof->execute();
$profRes = $prof->get_result();
$prof->close();
if (!$profRes || $profRes->num_rows === 0) {
    echo json_encode(["status" => "error", "message" => "No sitter profile found for this user"]);
    exit;
}

// Validate tasks json
$tasksArr = json_decode($tasksJson, true);
if (!is_array($tasksArr)) {
    echo json_encode(["status" => "error", "message" => "Invalid tasks JSON"]);
    exit;
}
$tasksJson = json_encode(array_values($tasksArr));

// Get existing progress/evidence/status so we don't destroy sitter work
$get = $conn->prepare("SELECT progress, evidence, status FROM care_tasks WHERE id = ? AND owner_id = ? LIMIT 1");
$get->bind_param("ii", $task_id, $owner_id);
$get->execute();
$getRes = $get->get_result();

if (!$getRes || $getRes->num_rows === 0) {
    echo json_encode(["status" => "error", "message" => "Task not found"]);
    exit;
}

$existing = $getRes->fetch_assoc();
$get->close();

// If sitter already started, block editing
if (($existing["status"] ?? "") === "in_progress") {
    echo json_encode(["status" => "error", "message" => "Task already started. Owner cannot edit."]);
    exit;
}

// Rebuild progress keys (keep old ticks if same task text)
$oldProgress = json_decode($existing["progress"] ?? "{}", true);
if (!is_array($oldProgress)) $oldProgress = [];

$newProgress = [];
foreach ($tasksArr as $t) {
    $k = (string)$t;
    $newProgress[$k] = isset($oldProgress[$k]) ? (bool)$oldProgress[$k] : false;
}
$progressJson = json_encode($newProgress);

// Keep existing evidence
$evidenceJson = $existing["evidence"] ?? null;

$sql = "
UPDATE care_tasks
SET sitter_id = ?, cat_id = ?, tasks = ?, progress = ?, task_date_only = ?, task_time = ?, address = ?, note = ?, evidence = ?
WHERE id = ? AND owner_id = ?
";

$stmt = $conn->prepare($sql);
$stmt->bind_param(
    "iisssssssii",
    $sitterIdForTasks,
    $cat_id,
    $tasksJson,
    $progressJson,
    $date,
    $time,
    $address,
    $note,
    $evidenceJson,
    $task_id,
    $owner_id
);

if ($stmt->execute()) {
    echo json_encode(["status" => "success", "message" => "Task updated"]);
} else {
    echo json_encode(["status" => "error", "message" => "Update failed: " . $conn->error]);
}

$stmt->close();
$conn->close();
?>
