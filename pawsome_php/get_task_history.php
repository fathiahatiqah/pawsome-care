<?php
header("Content-Type: application/json");
include "db_connection.php";

$owner_id = $_GET["owner_id"] ?? "";

if (!$owner_id) {
    echo json_encode(["status" => "error", "message" => "Missing owner_id"]);
    exit;
}

$sql = "
SELECT 
    ct.*,
    cats.cat_name,
    ct.progress AS progress_json,
    ct.evidence AS evidence_json
FROM care_tasks ct
JOIN cat_profiles cats ON cats.id = ct.cat_id
WHERE ct.owner_id = ?
  AND ct.status = 'completed'
ORDER BY ct.id DESC
";

$stmt = $conn->prepare($sql);
$stmt->bind_param("i", $owner_id);
$stmt->execute();
$result = $stmt->get_result();

$tasks = [];

while ($row = $result->fetch_assoc()) {
    $row["tasks"]       = json_decode($row["tasks"], true)          ?? [];
    $row["progress"]    = json_decode($row["progress_json"] ?? "{}", true) ?? [];
    $row["evidence"]    = json_decode($row["evidence_json"] ?? "[]", true) ?? [];
    $row["cat_name"]    = $row["cat_name"];
    $row["status"]      = $row["status"];
    $row["approval_status"] = $row["approval_status"] ?? null;

    unset($row["progress_json"], $row["evidence_json"]);

    $tasks[] = $row;
}

echo json_encode(["status" => "success", "data" => $tasks]);

$stmt->close();
$conn->close();
