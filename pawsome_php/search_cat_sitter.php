<?php
header('Content-Type: application/json');
include 'db_connection.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {

    $sitterId = $_POST['sitter_id'] ?? '';

    if (empty($sitterId)) {
        echo json_encode(['status' => 'error', 'message' => 'Sitter ID is required']);
        exit;
    }

    // sitterId here is users.id
    $stmt = $conn->prepare("
        SELECT id, username, email, phone 
        FROM users 
        WHERE id = ? AND role = 'cat_sitter'
    ");
    $stmt->bind_param("i", $sitterId);
    $stmt->execute();
    $userResult = $stmt->get_result();

    if ($userResult->num_rows === 0) {
        echo json_encode(['status' => 'error', 'message' => 'No cat sitter found with this ID']);
        exit;
    }

    $user = $userResult->fetch_assoc();

    // Get sitter profile id from cat_sitters
    $stmt2 = $conn->prepare("SELECT id FROM cat_sitters WHERE user_id = ?");
    $stmt2->bind_param("i", $sitterId);
    $stmt2->execute();
    $profileResult = $stmt2->get_result();

    if ($profileResult->num_rows === 0) {
        echo json_encode(['status' => 'error', 'message' => 'Cat sitter has no profile']);
        exit;
    }

    $profile = $profileResult->fetch_assoc();

    echo json_encode([
        'status' => 'success',
        'data' => [
            'sitter_profile_id' => $profile['id'],  // cat_sitters.id
            'username'         => $user['username'],
            'email'            => $user['email'],
            'phone'            => $user['phone']
        ]
    ]);
}
?>
