<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/database.php';

$body = getJsonBody();
$studentId = $body['studentId'] ?? null;
$piId = (int) ($body['piId'] ?? 0);
if (empty($studentId) || $piId <= 0) {
    jsonError('Student ID and piId are required');
    exit;
}

$pdo = getDb();
$stmt = $pdo->prepare('INSERT INTO assessments (student_id, pi_id, status) VALUES (?, ?, ?)');
$stmt->execute([$studentId, $piId, 'in_progress']);
$assessmentId = (int) $pdo->lastInsertId();
jsonSuccess(['assessmentId' => $assessmentId]);
