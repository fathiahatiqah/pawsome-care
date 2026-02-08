<?php
header("Content-Type: application/json");
include "db_connection.php";

if ($_SERVER["REQUEST_METHOD"] !== "POST") {
    echo json_encode(["status" => "error", "message" => "Invalid request method"]);
    exit;
}

$owner_id       = $_POST["owner_id"]       ?? "";
// care_tasks.sitter_id has FK -> users.id
// Accept sitter_user_id (preferred) or sitter_id (legacy) from the app.
$sitter_user_id = $_POST["sitter_user_id"] ?? ($_POST["sitter_id"] ?? "");
$cat_id         = $_POST["cat_id"]         ?? "";
$tasksJson      = $_POST["tasks"]          ?? "[]";
$date           = $_POST["date"]           ?? null;
$time           = $_POST["time"]           ?? null;
$address        = $_POST["address"]        ?? "";
$note           = $_POST["note"]           ?? "";

if (!$owner_id || !$sitter_user_id || !$cat_id || !$address) {
    echo json_encode(["status" => "error", "message" => "Missing required fields"]);
    exit;
}

// 🔁 Make sure tasks is valid JSON array
$tasksArr = json_decode($tasksJson, true);
if (!is_array($tasksArr)) {
    echo json_encode(["status" => "error", "message" => "Invalid tasks JSON"]);
    exit;
}
$tasksJson = json_encode(array_values($tasksArr)); // re-encode clean

// 🔎 Resolve sitter id to the FK target: users.id
// - Preferred: sitter_user_id (users.id)
// - Legacy: sitter_id (cat_sitters.id) -> map to cat_sitters.user_id
$sitter_user_id = trim((string)$sitter_user_id);
if ($sitter_user_id === '' || !ctype_digit($sitter_user_id)) {
    echo json_encode(["status" => "error", "message" => "Invalid sitter id"]);
    exit;
}

$sitterIdForTasks = (int)$sitter_user_id;

// If it's not an existing users.id, treat as legacy cat_sitters.id and map → user_id
$stmt = $conn->prepare("SELECT id FROM users WHERE id = ? LIMIT 1");
$stmt->bind_param("i", $sitterIdForTasks);
$stmt->execute();
$res = $stmt->get_result();
$stmt->close();

if ($res->num_rows === 0) {
    $legacyId = $sitterIdForTasks;
    $stmt = $conn->prepare("SELECT user_id FROM cat_sitters WHERE id = ? LIMIT 1");
    $stmt->bind_param("i", $legacyId);
    $stmt->execute();
    $res2 = $stmt->get_result();
    $stmt->close();

    if ($res2->num_rows === 0) {
        echo json_encode(["status" => "error", "message" => "Invalid sitter"]);
        exit;
    }
    $row = $res2->fetch_assoc();
    $sitterIdForTasks = (int)$row["user_id"]; // users.id
}

// Optional: ensure the sitter has a profile row
$stmt = $conn->prepare("SELECT id FROM cat_sitters WHERE user_id = ? LIMIT 1");
$stmt->bind_param("i", $sitterIdForTasks);
$stmt->execute();
$res3 = $stmt->get_result();
$stmt->close();

if ($res3->num_rows === 0) {
    echo json_encode(["status" => "error", "message" => "No sitter profile for this user"]);
    exit;
}

// 📝 Insert care task
$sql = "
    INSERT INTO care_tasks
    (owner_id, sitter_id, cat_id, tasks, task_date_only, task_time, address, note, status, approval_status, progress, evidence, sitter_note)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'pending', 'waiting', ?, ?, NULL)
";

$emptyProgress = json_encode(new stdClass()); // {}
$emptyEvidence = json_encode([]);             // []

$stmt = $conn->prepare($sql);

// ✅ FIX: 10 placeholders = 10 variables, so type string must be 10 chars
// owner_id(i), sitter_id(i), cat_id(i), tasks(s), date(s), time(s), address(s), note(s), progress(s), evidence(s)
// 3x i + 7x s  => "iiisssssss"
	$stmt->bind_param(
	    "iiisssssss",
	    $owner_id,
	    $sitterIdForTasks,
	    $cat_id,
    $tasksJson,
    $date,
    $time,
    $address,
    $note,
    $emptyProgress,
    $emptyEvidence
);

if ($stmt->execute()) {
    echo json_encode(["status" => "success", "message" => "Task added successfully"]);
} else {
    echo json_encode(["status" => "error", "message" => "DB error: " . $conn->error]);
}

$stmt->close();
$conn->close();
