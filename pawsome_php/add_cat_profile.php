<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST");
header("Access-Control-Allow-Headers: Content-Type");
header("Content-Type: application/json");

include 'db_connection.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    echo json_encode(['status' => 'error', 'message' => 'Invalid request method']);
    exit;
}

// Required fields
$owner_id = $_POST['owner_id'] ?? '';
$cat_name = $_POST['cat_name'] ?? '';

// Optional fields
$age = $_POST['age'] ?? '';
$gender = $_POST['gender'] ?? 'Unknown';
$breed = $_POST['breed'] ?? '';
$medical_history = $_POST['medical_history'] ?? '';
$behavior = $_POST['behavior'] ?? '';

if (empty($owner_id) || empty($cat_name)) {
    echo json_encode(['status' => 'error', 'message' => 'Missing required fields']);
    exit;
}

// --- Image upload ---
// Save into /pawsome_care/uploads/ (project root), and store ONLY the filename in DB.
// Flutter loads using: http://.../pawsome_care/uploads/<filename>
$imageName = null;
if (!empty($_FILES['cat_image']['name'])) {
    $targetDir = "../uploads/";
    if (!is_dir($targetDir)) {
        mkdir($targetDir, 0777, true);
    }

    $imageName = time() . '_' . basename($_FILES['cat_image']['name']);
    $targetFilePath = $targetDir . $imageName;

    if (!move_uploaded_file($_FILES['cat_image']['tmp_name'], $targetFilePath)) {
        echo json_encode(['status' => 'error', 'message' => 'Failed to upload image']);
        exit;
    }
}

// Insert into database
$stmt = $conn->prepare(
    "INSERT INTO cat_profiles (owner_id, cat_name, gender, breed, age, medical_history, behavior, cat_image)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)"
);

if (!$stmt) {
    echo json_encode(['status' => 'error', 'message' => 'Prepare failed: ' . $conn->error]);
    exit;
}

$owner_id_int = (int)$owner_id;
$age_int = is_numeric($age) ? (int)$age : 0;

$gender = trim((string)$gender);
if ($gender === '') $gender = 'Unknown';

$stmt->bind_param(
    "isssisss",
    $owner_id_int,
    $cat_name,
    $gender,
    $breed,
    $age_int,
    $medical_history,
    $behavior,
    $imageName
);

if ($stmt->execute()) {
    echo json_encode(['status' => 'success', 'message' => 'Cat profile added successfully!']);
} else {
    echo json_encode(['status' => 'error', 'message' => 'Database error: ' . $stmt->error]);
}

$stmt->close();
$conn->close();
?>
