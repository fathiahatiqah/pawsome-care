<?php
header('Content-Type: application/json');
include 'db_connection.php';

$email = trim($_POST['email'] ?? '');
$tac = trim($_POST['tac'] ?? '');
$new_password = $_POST['new_password'] ?? '';

$purpose = 'cat_owner_reset_password';

if ($email === '' || $tac === '' || $new_password === '') {
    echo json_encode(['status' => 'error', 'message' => 'Email, TAC and new password are required']);
    exit;
}

if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
    echo json_encode(['status' => 'error', 'message' => 'Invalid email']);
    exit;
}

if (strlen($tac) !== 6 || !ctype_digit($tac)) {
    echo json_encode(['status' => 'error', 'message' => 'TAC must be 6 digits']);
    exit;
}

if (strlen($new_password) < 6) {
    echo json_encode(['status' => 'error', 'message' => 'Password must be at least 6 characters']);
    exit;
}

// Ensure account exists (cat owner)
$chkUser = $conn->prepare("SELECT id FROM users WHERE email = ? AND role = 'cat_owner' LIMIT 1");
if (!$chkUser) {
    echo json_encode(['status' => 'error', 'message' => 'Prepare failed: ' . $conn->error]);
    exit;
}
$chkUser->bind_param('s', $email);
$chkUser->execute();
$resUser = $chkUser->get_result();
if (!$resUser || $resUser->num_rows === 0) {
    $chkUser->close();
    echo json_encode(['status' => 'error', 'message' => 'Email not found']);
    exit;
}
$userRow = $resUser->fetch_assoc();
$userId = (int)($userRow['id'] ?? 0);
$chkUser->close();

$conn->begin_transaction();

try {
    // Verify TAC
    $selTac = $conn->prepare('SELECT tac_hash, expires_at FROM email_tac WHERE email = ? AND purpose = ? LIMIT 1');
    if (!$selTac) {
        throw new Exception('Prepare failed: ' . $conn->error);
    }
    $selTac->bind_param('ss', $email, $purpose);
    $selTac->execute();
    $resTac = $selTac->get_result();

    if (!$resTac || $resTac->num_rows === 0) {
        $selTac->close();
        throw new Exception('No TAC found. Please request TAC again.');
    }

    $rowTac = $resTac->fetch_assoc();
    $selTac->close();

    $expiresAt = strtotime($rowTac['expires_at'] ?? '');
    if (!$expiresAt || time() > $expiresAt) {
        $delExpired = $conn->prepare('DELETE FROM email_tac WHERE email = ? AND purpose = ?');
        if ($delExpired) {
            $delExpired->bind_param('ss', $email, $purpose);
            $delExpired->execute();
            $delExpired->close();
        }
        throw new Exception('TAC expired. Please request a new TAC.');
    }

    if (!password_verify($tac, $rowTac['tac_hash'])) {
        throw new Exception('Invalid TAC.');
    }

    // Update password
    $hashed = password_hash($new_password, PASSWORD_BCRYPT);
    $upd = $conn->prepare('UPDATE users SET password = ? WHERE id = ?');
    if (!$upd) {
        throw new Exception('Prepare failed: ' . $conn->error);
    }
    $upd->bind_param('si', $hashed, $userId);
    if (!$upd->execute()) {
        $upd->close();
        throw new Exception('Database error: ' . $upd->error);
    }
    $upd->close();

    // Remove TAC after success
    $delTac = $conn->prepare('DELETE FROM email_tac WHERE email = ? AND purpose = ?');
    if ($delTac) {
        $delTac->bind_param('ss', $email, $purpose);
        $delTac->execute();
        $delTac->close();
    }

    $conn->commit();

    echo json_encode(['status' => 'success', 'message' => 'Password reset successful']);
} catch (Exception $e) {
    $conn->rollback();
    echo json_encode(['status' => 'error', 'message' => $e->getMessage()]);
}

$conn->close();
?>
