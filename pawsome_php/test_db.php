<?php
include __DIR__ . '/db_connection.php';

if ($conn->connect_error) {
    die("❌ Connection failed: " . $conn->connect_error);
}
echo "✅ Database connection successful!";
?>
