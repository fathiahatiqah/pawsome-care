<?php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");

// Always return JSON even on fatal errors
register_shutdown_function(function () {
  $err = error_get_last();
  if ($err && in_array($err['type'], [E_ERROR, E_PARSE, E_CORE_ERROR, E_COMPILE_ERROR], true)) {
    http_response_code(500);
    echo json_encode([
      "status" => "error",
      "message" => "Fatal error: " . $err['message'],
      "file" => $err['file'],
      "line" => $err['line']
    ]);
  }
});

error_reporting(E_ALL);
ini_set('display_errors', 0);

try {
  // ✅ Use your correct DB connection file
  include "db_connection.php";

  if (!isset($conn) || !($conn instanceof mysqli)) {
    http_response_code(500);
    echo json_encode([
      "status" => "error",
      "message" => "Database connection not available. Check db_connection.php defines \$conn as mysqli."
    ]);
    exit;
  }

  $raw = file_get_contents("php://input");
  if ($raw === false || trim($raw) === "") {
    http_response_code(400);
    echo json_encode(["status" => "error", "message" => "Empty request body"]);
    exit;
  }

  $data = json_decode($raw, true);
  if (!is_array($data)) {
    http_response_code(400);
    echo json_encode(["status" => "error", "message" => "Invalid JSON body"]);
    exit;
  }

  $id = isset($data["id"]) ? intval($data["id"]) : 0;

  if ($id <= 0) {
    http_response_code(400);
    echo json_encode(["status" => "error", "message" => "Missing reminder id"]);
    exit;
  }

  // ✅ FIX: delete by id ONLY (no reminder_type filter)
  $sql = "DELETE FROM health_reminders WHERE id=?";
  $stmt = $conn->prepare($sql);

  if (!$stmt) {
    http_response_code(500);
    echo json_encode(["status" => "error", "message" => "Prepare failed: " . $conn->error]);
    exit;
  }

  $stmt->bind_param("i", $id);

  if ($stmt->execute()) {
    if ($stmt->affected_rows === 0) {
      echo json_encode([
        "status" => "error",
        "message" => "No rows deleted. Check if the id exists."
      ]);
    } else {
      echo json_encode([
        "status" => "success",
        "message" => "Veterinary reminder deleted"
      ]);
    }
  } else {
    http_response_code(500);
    echo json_encode([
      "status" => "error",
      "message" => "Delete failed: " . $stmt->error
    ]);
  }

  $stmt->close();
  $conn->close();
} catch (Throwable $e) {
  http_response_code(500);
  echo json_encode([
    "status" => "error",
    "message" => "Server exception: " . $e->getMessage()
  ]);
}
?>
