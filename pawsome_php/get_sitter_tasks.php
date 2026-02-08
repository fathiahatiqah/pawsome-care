<?php
header("Content-Type: application/json");
include "db_connection.php";

$sitter_id = $_GET["sitter_id"] ?? "";

if (!$sitter_id) {
    echo json_encode([
        "status" => "error",
        "message" => "Missing sitter_id"
    ]);
    exit;
}

// Resolve sitter id to users.id (care_tasks.sitter_id FK target).
$raw = trim((string)$sitter_id);
if ($raw === '' || !ctype_digit($raw)) {
    echo json_encode(["status" => "error", "message" => "Invalid sitter_id"]);
    exit;
}

$id = (int)$raw;
$sitterUserId = $id;

// If provided id isn't a users.id, treat it as legacy cat_sitters.id and map to user_id.
$stmtCheck = $conn->prepare("SELECT id FROM users WHERE id = ? LIMIT 1");
$stmtCheck->bind_param("i", $id);
$stmtCheck->execute();
$resCheck = $stmtCheck->get_result();
if ($resCheck->num_rows === 0) {
    $stmtMap = $conn->prepare("SELECT user_id FROM cat_sitters WHERE id = ? LIMIT 1");
    $stmtMap->bind_param("i", $id);
    $stmtMap->execute();
    $resMap = $stmtMap->get_result();
    if ($resMap->num_rows > 0) {
        $rowMap = $resMap->fetch_assoc();
        $sitterUserId = (int)$rowMap["user_id"];
    }
    $stmtMap->close();
}
$stmtCheck->close();

// Final verification
$stmtVerify = $conn->prepare("SELECT id FROM users WHERE id = ? LIMIT 1");
$stmtVerify->bind_param("i", $sitterUserId);
$stmtVerify->execute();
$resVerify = $stmtVerify->get_result();
if ($resVerify->num_rows === 0) {
    echo json_encode(["status" => "error", "message" => "Invalid sitter_id"]);
    exit;
}
$stmtVerify->close();

$sql = "
SELECT 
    ct.*,
    cats.cat_name
FROM care_tasks ct
JOIN cat_profiles cats ON cats.id = ct.cat_id
WHERE ct.sitter_id = ?
ORDER BY ct.id DESC
";

$stmt = $conn->prepare($sql);
$stmt->bind_param("i", $sitterUserId);
$stmt->execute();
$result = $stmt->get_result();

$tasks = [];

while ($row = $result->fetch_assoc()) {

    // tasks must be array
    $tasksArr = json_decode($row["tasks"] ?? "[]", true);
    if (!is_array($tasksArr)) $tasksArr = [];
    $row["tasks"] = array_values($tasksArr);

    // progress must be OBJECT {} when empty, otherwise map
    $prog = json_decode($row["progress"] ?? "{}", true);
    if (!is_array($prog)) $prog = [];

    // if empty -> force {} not []
    if (empty($prog)) {
        $row["progress"] = (object)[];
    } else {
        // keep associative array for JSON object
        $row["progress"] = $prog;
    }

    // evidence must be array
    $ev = json_decode($row["evidence"] ?? "[]", true);
    if (!is_array($ev)) $ev = [];
    $row["evidence"] = array_values($ev);

    $tasks[] = $row;
}

echo json_encode([
    "status" => "success",
    "data" => $tasks
]);

$stmt->close();
$conn->close();
