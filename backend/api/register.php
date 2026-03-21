<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/database.php';

$body = getJsonBody();
$studentId = trim($body['student_id'] ?? '');
$firstName = trim($body['first_name'] ?? '');
$lastName = trim($body['last_name'] ?? '');
$password = $body['password'] ?? '';

if (empty($studentId) || empty($firstName) || empty($lastName) || empty($password)) {
    jsonError('All fields are required');
    exit;
}

$pdo = getDb();

// Check if student already exists
$stmt = $pdo->prepare('SELECT id FROM students WHERE student_id = ?');
$stmt->execute([$studentId]);
if ($stmt->fetch()) {
    jsonError('Student ID is already registered');
    exit;
}

$passwordHash = password_hash($password, PASSWORD_DEFAULT);
$stmt = $pdo->prepare('INSERT INTO students (student_id, first_name, last_name, password_hash) VALUES (?, ?, ?, ?)');
$stmt->execute([$studentId, $firstName, $lastName, $passwordHash]);

jsonSuccess(['message' => 'Registration successful']);
