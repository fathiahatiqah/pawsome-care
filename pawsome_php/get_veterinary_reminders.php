<?php
header('Content-Type: application/json');
include 'db_connection.php';

$query = "SELECT * FROM health_reminders WHERE reminder_type = 'veterinary' ORDER BY reminder_date DESC";
$result = $conn->query($query);

if ($result->num_rows > 0) {
    $reminders = [];
    while ($row = $result->fetch_assoc()) {
        $reminders[] = $row;
    }
    echo json_encode(['status' => 'success', 'data' => $reminders]);
} else {
    echo json_encode(['status' => 'success', 'data' => []]);
}
$conn->close();
?>
