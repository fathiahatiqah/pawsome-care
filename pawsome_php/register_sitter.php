<?php
header('Content-Type: application/json');
include "db_connection.php";

$email = trim($_POST['email'] ?? '');
$phone = trim($_POST['phone'] ?? '');
$password = $_POST['password'] ?? '';

// ✅ TAC is no longer required for registration (kept only for backward compatibility)
$tac = trim($_POST['tac'] ?? '');

if ($email === "" || $phone === "" || $password === "") {
    echo json_encode(['status' => 'error', 'message' => 'Email, phone and password are required']);
    exit;
}

if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
    echo json_encode(['status' => 'error', 'message' => 'Invalid email']);
    exit;
}

if (strlen($password) < 6) {
    echo json_encode(['status' => 'error', 'message' => 'Password must be at least 6 characters']);
    exit;
}

$conn->begin_transaction();

try {
    // 1) Ensure email not already registered
    $check = $conn->prepare("SELECT id FROM users WHERE email = ? LIMIT 1");
    if (!$check) throw new Exception("Prepare failed: " . $conn->error);

    $check->bind_param("s", $email);
    $check->execute();
    $checkRes = $check->get_result();
    if ($checkRes && $checkRes->num_rows > 0) {
        $check->close();
        throw new Exception("Email already registered.");
    }
    $check->close();

    // 2) Register user: use email as username
    $username = $email;
    $hashedPassword = password_hash($password, PASSWORD_BCRYPT);

    $stmt = $conn->prepare("INSERT INTO users (username, email, phone, password, role) VALUES (?, ?, ?, ?, 'cat_sitter')");
    if (!$stmt) throw new Exception("Prepare failed: " . $conn->error);

    $stmt->bind_param("ssss", $username, $email, $phone, $hashedPassword);
    if (!$stmt->execute()) {
        $stmt->close();
        throw new Exception("Database error: " . $stmt->error);
    }

    $userId = (int)$conn->insert_id;
    $stmt->close();

    // 3) Create cat_sitters profile row (minimal; sitter can fill the rest later)
    $stmtS = $conn->prepare("INSERT INTO cat_sitters (user_id, phone, email) VALUES (?, ?, ?)");
    if (!$stmtS) throw new Exception("Prepare failed: " . $conn->error);

    $stmtS->bind_param("iss", $userId, $phone, $email);
    if (!$stmtS->execute()) {
        $stmtS->close();
        throw new Exception("Database error: " . $stmtS->error);
    }
    $sitterId = (int)$conn->insert_id;
    $stmtS->close();

    // 4) Optional cleanup: remove any old registration TAC for this email
    $purpose = "cat_sitter_register";
    $delTac = $conn->prepare("DELETE FROM email_tac WHERE email = ? AND purpose = ?");
    if ($delTac) {
        $delTac->bind_param("ss", $email, $purpose);
        $delTac->execute();
        $delTac->close();
    }

    $conn->commit();

    echo json_encode([
        'status' => 'success',
        'message' => 'Cat sitter registered successfully',
        'user_id' => $userId,
        'sitter_id' => $sitterId
    ]);
} catch (Exception $e) {
    $conn->rollback();
    echo json_encode(['status' => 'error', 'message' => $e->getMessage()]);
}

$conn->close();
?>
