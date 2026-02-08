<?php
header("Content-Type: application/json");
include "db_connection.php";

// Accept x-www-form-urlencoded POST (from ApiService.post) or JSON
$raw = file_get_contents("php://input");
$json = json_decode($raw, true);
$data = is_array($json) ? $json : $_POST;

$task_id  = $data["task_id"] ?? "";
$decision = $data["decision"] ?? ""; // approved / rejected
$comment  = $data["comment"] ?? ""; // optional

if (!$task_id || !$decision) {
    echo json_encode([
        "status" => "error",
        "message" => "Missing task_id or decision"
    ]);
    exit;
}

$task_id = (int)$task_id;
$decision = strtolower(trim($decision));

// Normalize comment
$comment = trim((string)$comment);

/**
 * Store owner review comments without changing the database schema:
 * - Reuse care_tasks.note and append a labeled section.
 * - If a previous "Owner Comment:" section exists, replace it.
 */
function build_note_with_owner_comment($existing_note, $new_comment)
{
    $existing_note = (string)$existing_note;
    $new_comment = trim((string)$new_comment);

    if ($new_comment === "") {
        return $existing_note;
    }

    // Remove any previous Owner Comment section
    $marker = "\n\nOwner Comment:";
    $pos = strpos($existing_note, $marker);
    if ($pos !== false) {
        $existing_note = substr($existing_note, 0, $pos);
    } else {
        // If note starts with Owner Comment:, also strip it
        $marker2 = "Owner Comment:";
        if (strpos(ltrim($existing_note), $marker2) === 0) {
            $existing_note = "";
        }
    }

    $existing_note = rtrim($existing_note);
    if ($existing_note !== "") {
        $existing_note .= "\n\n";
    }

    return $existing_note . "Owner Comment:\n" . $new_comment;
}

if ($decision === "approved") {
    $sql = "
        UPDATE care_tasks
        SET status = 'completed',
            approval_status = 'approved'
        WHERE id = ?
    ";
} elseif ($decision === "rejected") {
    $sql = "
        UPDATE care_tasks
        SET status = 'in_progress',
            approval_status = 'rejected'
        WHERE id = ?
    ";
} else {
    echo json_encode([
        "status" => "error",
        "message" => "Invalid decision"
    ]);
    exit;
}

$stmt = $conn->prepare($sql);
if (!$stmt) {
    echo json_encode([
        "status" => "error",
        "message" => "Prepare failed: " . $conn->error
    ]);
    exit;
}

$stmt->bind_param("i", $task_id);

if ($stmt->execute()) {

    // Persist owner comment (optional) into care_tasks.note
    if ($comment !== "") {
        $sel = $conn->prepare("SELECT note FROM care_tasks WHERE id = ?");
        if ($sel) {
            $sel->bind_param("i", $task_id);
            if ($sel->execute()) {
                $r = $sel->get_result();
                $row = $r ? $r->fetch_assoc() : null;
                $existing_note = $row ? ($row["note"] ?? "") : "";

                $new_note = build_note_with_owner_comment($existing_note, $comment);

                $upd = $conn->prepare("UPDATE care_tasks SET note = ? WHERE id = ?");
                if ($upd) {
                    $upd->bind_param("si", $new_note, $task_id);
                    $upd->execute();
                    $upd->close();
                }
            }
            $sel->close();
        }
    }

    echo json_encode([
        "status" => "success",
        "message" => "Task updated successfully"
    ]);
} else {
    echo json_encode([
        "status" => "error",
        "message" => "Database error: " . $stmt->error
    ]);
}

$stmt->close();
$conn->close();
?>
