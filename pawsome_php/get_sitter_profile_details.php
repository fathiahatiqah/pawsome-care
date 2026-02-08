<?php
header("Content-Type: application/json");
include "db_connection.php";

$sitter_id = $_GET['sitter_id'] ?? '';
if ($sitter_id === '' || !is_numeric($sitter_id)) {
    echo json_encode([
        'status' => 'error',
        'message' => 'Missing sitter_id'
    ]);
    exit;
}

$sitter_id = (int)$sitter_id;

$sql = "
    SELECT
        cs.id AS sitter_id,
        cs.user_id AS user_id,
        cs.full_name,
        cs.phone,
        cs.email,
        cs.ic_number,
        cs.experience,
        cs.certification_file,
        cs.profile_picture,
        u.username,
        u.role
    FROM cat_sitters cs
    JOIN users u ON u.id = cs.user_id
    WHERE cs.id = ?
    LIMIT 1
";

$stmt = $conn->prepare($sql);
if (!$stmt) {
    echo json_encode([
        'status' => 'error',
        'message' => 'Prepare failed: ' . $conn->error
    ]);
    exit;
}

$stmt->bind_param('i', $sitter_id);
$stmt->execute();
$res = $stmt->get_result();

if (!$res || $res->num_rows === 0) {
    echo json_encode([
        'status' => 'error',
        'message' => 'Sitter not found'
    ]);
    exit;
}

$row = $res->fetch_assoc();

// Add IC card image paths (stored as files; no DB schema change)
$icDir = "uploads/ic_cards/";
$front = "";
$back = "";

$frontMatches = glob($icDir . "ic_front_sitter_" . $sitter_id . ".*");
if ($frontMatches && count($frontMatches) > 0) {
    $front = str_replace("\\", "/", $frontMatches[0]);
}

$backMatches = glob($icDir . "ic_back_sitter_" . $sitter_id . ".*");
if ($backMatches && count($backMatches) > 0) {
    $back = str_replace("\\", "/", $backMatches[0]);
}

$row["ic_front_image"] = $front;
$row["ic_back_image"] = $back;

echo json_encode([
    'status' => 'success',
    'data' => $row
]);

$stmt->close();
$conn->close();
?>
