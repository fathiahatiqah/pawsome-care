<?php
include 'db_connection.php';
header('Content-Type: application/json');

$id = $_POST['id'] ?? '';
$name = $_POST['cat_name'] ?? '';
$age = $_POST['age'] ?? '';
$gender = $_POST['gender'] ?? 'Unknown';
$breed = $_POST['breed'] ?? '';
$medical = $_POST['medical_history'] ?? '';
$behavior = $_POST['behavior'] ?? '';

if (empty($id) || empty($name)) {
    echo json_encode(['status' => 'error', 'message' => 'Missing required fields']);
    exit;
}

// Handle image upload (optional)
// Save into /pawsome_care/uploads/ (project root), and store ONLY filename in DB.
$imageName = null;
if (!empty($_FILES['cat_image']['name'])) {
    $targetDir = "../uploads/";
    if (!is_dir($targetDir)) mkdir($targetDir, 0777, true);

    $imageName = time() . '_' . basename($_FILES['cat_image']['name']);
    $targetFilePath = $targetDir . $imageName;
    move_uploaded_file($_FILES["cat_image"]["tmp_name"], $targetFilePath);
}

$sql = "UPDATE cat_profiles SET cat_name=?, age=?, gender=?, breed=?, medical_history=?, behavior=?";
if ($imageName) $sql .= ", cat_image=?";
$sql .= " WHERE id=?";

$stmt = $conn->prepare($sql);
if (!$stmt) {
    echo json_encode(['status' => 'error', 'message' => 'Prepare failed']);
    exit;
}

$gender = trim((string)$gender);
if ($gender === '') $gender = 'Unknown';

if ($imageName) {
    $stmt->bind_param("sssssssi", $name, $age, $gender, $breed, $medical, $behavior, $imageName, $id);
} else {
    $stmt->bind_param("ssssssi", $name, $age, $gender, $breed, $medical, $behavior, $id);
}

if ($stmt->execute()) {
    echo json_encode(['status' => 'success', 'message' => 'Cat profile updated successfully']);
} else {
    echo json_encode(['status' => 'error', 'message' => 'Update failed']);
}

$stmt->close();
$conn->close();
?>
