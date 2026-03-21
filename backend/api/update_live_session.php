<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/database.php';

$body = getJsonBody();
$assessmentId = (int) ($body['assessmentId'] ?? 0);
$currentQuestion = (int) ($body['currentQuestion'] ?? 0);
$duration = (int) ($body['duration'] ?? 0);
if ($assessmentId <= 0) {
    jsonError('Assessment ID is required');
    exit;
}

$pdo = getDb();
$stmt = $pdo->prepare('UPDATE assessments SET current_question = ?, duration_seconds = ? WHERE id = ?');
$stmt->execute([$currentQuestion, $duration, $assessmentId]);
jsonSuccess();
