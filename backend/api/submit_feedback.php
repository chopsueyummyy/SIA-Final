<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/send_result_email.php';

$body = getJsonBody();
$assessmentId = (int) ($body['assessmentId'] ?? 0);
$counselorId = (int) ($body['counselorId'] ?? 0);
$action = $body['action'] ?? '';
if ($assessmentId <= 0 || $counselorId <= 0 || !in_array($action, ['approved', 'rejected', 'modified'])) {
    jsonError('assessmentId, counselorId, and action (approved/rejected/modified) are required');
    exit;
}

$pdo = getDb();
$newStatus = ($action === 'approved' || $action === 'modified') ? 'approved' : 'rejected';
$feedbackNotes = $body['feedbackNotes'] ?? null;
$rating = isset($body['rating']) ? (int) $body['rating'] : null;
$comment = $body['comment'] ?? null;
$modifiedCourseId = isset($body['modifiedCourseId']) ? (int) $body['modifiedCourseId'] : null;

$stmt = $pdo->prepare('UPDATE assessment_results SET status = ? WHERE assessment_id = ?');
$stmt->execute([$newStatus, $assessmentId]);

$stmtFb = $pdo->prepare('INSERT INTO counselor_feedback (assessment_id, counselor_id, action, feedback_notes, rating, comment, modified_course_id) VALUES (?, ?, ?, ?, ?, ?, ?)');
$stmtFb->execute([$assessmentId, $counselorId, $action, $feedbackNotes, $rating, $comment, $modifiedCourseId ?: null]);

// Send email to student when results are approved or rejected
if ($newStatus === 'approved') {
    sendResultApprovalEmail($pdo, $assessmentId);
} elseif ($newStatus === 'rejected') {
    sendResultRejectionEmail($pdo, $assessmentId, $feedbackNotes);
}

jsonSuccess(['message' => 'Feedback submitted successfully']);
