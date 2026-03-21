<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/database.php';

$body = getJsonBody();
$studentId = $body['studentId'] ?? null;
if (empty($studentId)) {
    jsonError('Student ID is required');
    exit;
}

$email = trim($body['email'] ?? '');
if (empty($email)) {
    jsonError('School email is required');
    exit;
}
if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
    jsonError('Please enter a valid school email address');
    exit;
}

$pdo = getDb();
$stmt = $pdo->prepare('INSERT INTO personal_info (student_id, first_name, last_name, middle_name, suffix, birthdate, age, gender, strand, grade_level, email)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)');
$stmt->execute([
    $studentId,
    $body['firstName'] ?? '',
    $body['lastName'] ?? '',
    $body['middleName'] ?? null,
    $body['suffix'] ?? null,
    $body['birthdate'] ?? null,
    (int) ($body['age'] ?? 0),
    $body['gender'] ?? '',
    $body['strand'] ?? '',
    $body['gradeLevel'] ?? '',
    $email,
]);
$piId = (int) $pdo->lastInsertId();
jsonSuccess(['piId' => $piId]);
