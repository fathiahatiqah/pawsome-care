<?php

// ENABLE error reporting so Flutter can get JSON errors
ini_set('display_errors', 1);
ini_set('display_startup_errors', 1);
error_reporting(E_ALL);

header('Content-Type: application/json');

$servername = "localhost";
$username = "root";
$password = "";
$dbname = "pawsomecare";

$conn = new mysqli($servername, $username, $password, $dbname);

// If connection fails, return JSON error
if ($conn->connect_error) {
    echo json_encode([
        'status' => 'error',
        'message' => 'Database connection failed: ' . $conn->connect_error
    ]);
    exit;
}
?>
