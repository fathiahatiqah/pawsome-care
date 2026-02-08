<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST");
header("Access-Control-Allow-Headers: Content-Type");
header("Content-Type: application/json");

include 'db_connection.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    echo json_encode(["status" => "error", "message" => "Invalid request method."]);
    exit;
}

$identifier = $_POST['username'] ?? ''; // keep field name for compatibility
$password = $_POST['password'] ?? '';

if (empty($identifier) || empty($password)) {
    echo json_encode(["status" => "error", "message" => "Please enter email and password."]);
    exit;
}

// 1️⃣ Get user (role = cat_sitter)
$sql = "SELECT * FROM users WHERE (username = ? OR email = ?) AND role = 'cat_sitter' LIMIT 1";
$stmt = $conn->prepare($sql);
$stmt->bind_param("ss", $identifier, $identifier);
$stmt->execute();
$result = $stmt->get_result();

if ($result->num_rows === 0) {
    echo json_encode(["status" => "error", "message" => "Cat sitter not found."]);
    exit;
}

$user = $result->fetch_assoc();

// 2️⃣ Check password
if (!password_verify($password, $user['password'])) {
    echo json_encode(["status" => "error", "message" => "Incorrect password."]);
    exit;
}

// 3️⃣ Get the REAL sitter_id from cat_sitters (this must match care_tasks.sitter_id)
$sitterProfileSql = "SELECT id FROM cat_sitters WHERE user_id = ? LIMIT 1";
$stmt2 = $conn->prepare($sitterProfileSql);
$stmt2->bind_param("i", $user['id']);
$stmt2->execute();
$profResult = $stmt2->get_result();

if ($profResult->num_rows === 0) {
    echo json_encode(["status" => "error", "message" => "Sitter profile not found."]);
    exit;
}

$profile = $profResult->fetch_assoc();
$sitter_id = (int)$profile['id'];

// 4️⃣ Return both user_id and sitter_id
echo json_encode([
    "status"     => "success",
    "message"    => "Login successful!",
    "user_id"    => (int)$user['id'],   // users.id
    "sitter_id"  => $sitter_id,         // cat_sitters.id -> matches care_tasks.sitter_id
    "username"   => $user['username'],
    "role"       => $user['role'],
]);
?>
