<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json");

include 'db_connection.php';

// If cat_id is provided, filter by cat_id.
// If not provided, return all medication reminders.
// This fixes the case where the Flutter app calls this endpoint without cat_id
// (previously defaulted to cat_id=1, so reminders for other cats never showed).

$has_cat_id = isset($_GET['cat_id']) && $_GET['cat_id'] !== '';

if ($has_cat_id) {
    $cat_id = intval($_GET['cat_id']);
    $sql = "SELECT * FROM health_reminders WHERE reminder_type = 'medication' AND cat_id = ? ORDER BY reminder_date DESC";
    $stmt = $conn->prepare($sql);
    $stmt->bind_param("i", $cat_id);
} else {
    $sql = "SELECT * FROM health_reminders WHERE reminder_type = 'medication' ORDER BY reminder_date DESC";
    $stmt = $conn->prepare($sql);
}

$stmt->execute();
$result = $stmt->get_result();

$reminders = [];
while ($row = $result->fetch_assoc()) {
    $reminders[] = $row;
}

echo json_encode(['status' => 'success', 'data' => $reminders]);
$stmt->close();
$conn->close();
?>
