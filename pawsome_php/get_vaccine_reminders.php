<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json");
include 'db_connection.php';

// If cat_id is provided, filter by that cat.
// If not provided, return all vaccination reminders.
// This fixes Flutter calling the endpoint without cat_id (previously defaulted to 1).

$has_cat_id = isset($_GET['cat_id']) && $_GET['cat_id'] !== '';

if ($has_cat_id) {
    $cat_id = intval($_GET['cat_id']);
    $sql = "SELECT 
                id,
                cat_name,
                reminder_date,
                vaccine_name,
                veterinary_name,
                vet_phone_num,
                details,
                notes
            FROM health_reminders
            WHERE reminder_type = 'vaccination' AND cat_id = ?
            ORDER BY reminder_date DESC";
    $stmt = $conn->prepare($sql);
    $stmt->bind_param("i", $cat_id);
} else {
    $sql = "SELECT 
                id,
                cat_name,
                reminder_date,
                vaccine_name,
                veterinary_name,
                vet_phone_num,
                details,
                notes
            FROM health_reminders
            WHERE reminder_type = 'vaccination'
            ORDER BY reminder_date DESC";
    $stmt = $conn->prepare($sql);
}

$stmt->execute();
$result = $stmt->get_result();

$data = [];
while ($row = $result->fetch_assoc()) {
    $data[] = $row;
}

echo json_encode(["status" => "success", "data" => $data]);

$stmt->close();
$conn->close();
?>
