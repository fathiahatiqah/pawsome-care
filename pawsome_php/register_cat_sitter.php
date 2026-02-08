<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST");
header("Access-Control-Allow-Headers: Content-Type");
header("Content-Type: application/json");

// ✅ Database connection
$servername = "localhost";
$username = "root";
$password = "";
$dbname = "pawsomecare";

$conn = new mysqli($servername, $username, $password, $dbname);

if ($conn->connect_error) {
    echo json_encode(["status" => "error", "message" => "Database connection failed: " . $conn->connect_error]);
    exit;
}

// ✅ Ensure POST method
if ($_SERVER["REQUEST_METHOD"] !== "POST") {
    echo json_encode(["status" => "error", "message" => "Invalid request method."]);
    exit;
}

// ✅ Retrieve form-data from Flutter (not JSON)
$username = $_POST['username'] ?? '';
$password = $_POST['password'] ?? '';
$fullname = $_POST['full_name'] ?? '';
$phone = $_POST['phone'] ?? '';
$email = $_POST['email'] ?? '';
$ic_number = $_POST['ic_number'] ?? '';
$experience = $_POST['experience'] ?? '';
$certFile = null;

// ✅ Handle optional file upload
if (!empty($_FILES['certification_file']['name'])) {
    $targetDir = "uploads/";
    if (!is_dir($targetDir)) mkdir($targetDir, 0777, true);
    $fileName = time() . "_" . basename($_FILES["certification_file"]["name"]);
    $targetFile = $targetDir . $fileName;
    if (move_uploaded_file($_FILES["certification_file"]["tmp_name"], $targetFile)) {
        $certFile = $targetFile;
    }
}

// ✅ Validate required fields
if (empty($username) || empty($password) || empty($fullname)) {
    echo json_encode(["status" => "error", "message" => "Missing required fields."]);
    exit;
}

// ✅ Hash password
$hashedPassword = password_hash($password, PASSWORD_DEFAULT);

$conn->begin_transaction();

try {
    // ✅ Insert into users table
    $stmtUser = $conn->prepare("INSERT INTO users (username, email, phone, password, role) VALUES (?, ?, ?, ?, 'cat_sitter')");
    $stmtUser->bind_param("ssss", $username, $email, $phone, $hashedPassword);
    $stmtUser->execute();
    $user_id = $stmtUser->insert_id;

    // ✅ Insert into cat_sitters table
    $stmtCat = $conn->prepare("
        INSERT INTO cat_sitters (user_id, full_name, phone, email, ic_number, experience, certification_file)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ");
    $stmtCat->bind_param("issssss", $user_id, $fullname, $phone, $email, $ic_number, $experience, $certFile);
    $stmtCat->execute();

    $conn->commit();
    echo json_encode(["status" => "success", "message" => "Cat sitter registered successfully!"]);

} catch (Exception $e) {
    $conn->rollback();
    echo json_encode(["status" => "error", "message" => "Registration failed: " . $e->getMessage()]);
}

$conn->close();
?>
