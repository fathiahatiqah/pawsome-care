<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");

include 'db_connection.php';

$has_cat_id = isset($_GET['cat_id']) && $_GET['cat_id'] !== '';

// If cat_id is provided, filter by that cat.
// If cat_id is not provided, return all grooming reminders.
// This fixes the Flutter screen calling this endpoint without cat_id
// (previously defaulted to cat_id=1 so reminders for other cats never showed).

if ($has_cat_id) {
    $cat_id = intval($_GET['cat_id']);

    $sql = "SELECT id, cat_id, cat_name, type, reminder_date, details, notes
            FROM health_reminders
            WHERE reminder_type = 'grooming' AND cat_id = ?
            ORDER BY reminder_date DESC";

    $stmt = $conn->prepare($sql);
    if (!$stmt) {
        echo json_encode(["status" => "error", "message" => "SQL prepare failed: " . $conn->error]);
        exit;
    }
    $stmt->bind_param("i", $cat_id);
} else {
    $sql = "SELECT id, cat_id, cat_name, type, reminder_date, details, notes
            FROM health_reminders
            WHERE reminder_type = 'grooming'
            ORDER BY reminder_date DESC";

    $stmt = $conn->prepare($sql);
    if (!$stmt) {
        echo json_encode(["status" => "error", "message" => "SQL prepare failed: " . $conn->error]);
        exit;
    }
}

$stmt->execute();
$result = $stmt->get_result();

$reminders = [];
while ($row = $result->fetch_assoc()) {
    $reminders[] = $row;
}

echo json_encode(["status" => "success", "data" => $reminders]);

$stmt->close();
$conn->close();
?>
