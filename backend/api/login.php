<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/database.php';

$body = getJsonBody();
$role = $body['role'] ?? '';
$password = $body['password'] ?? '';

if (empty($role) || empty($password)) {
    jsonError('Role and password are required');
    exit;
}

$pdo = getDb();

if ($role === 'student') {
    $studentId = trim($body['student_id'] ?? '');
    if (empty($studentId)) {
        jsonError('Student ID is required');
        exit;
    }
    $stmt = $pdo->prepare('SELECT id, student_id, first_name, last_name, password_hash FROM students WHERE student_id = ?');
    $stmt->execute([$studentId]);
    $row = $stmt->fetch();
    if (!$row || !password_verify($password, $row['password_hash'])) {
        jsonError('Invalid student ID or password');
        exit;
    }
    // Check for the most recent assessment's status
    $stmtLatest = $pdo->prepare('
        SELECT a.id, a.status as a_status, ar.status as ar_status 
        FROM assessments a
        LEFT JOIN assessment_results ar ON ar.assessment_id = a.id
        WHERE a.student_id = ? 
        ORDER BY a.id DESC LIMIT 1
    ');
    $stmtLatest->execute([$studentId]);
    $latest = $stmtLatest->fetch();
    
    $assessmentId = null;
    $assessmentStatus = 'none';
    if ($latest) {
        $assessmentId = (int) $latest['id'];
        if (!empty($latest['ar_status'])) {
            $assessmentStatus = $latest['ar_status']; // 'approved', 'rejected', 'pending_review'
        } else {
            $assessmentStatus = $latest['a_status']; // 'in_progress', 'submitted'
        }
    }

    $hasApproved = ($assessmentStatus === 'approved');

    jsonSuccess([
        'studentId' => $row['student_id'],
        'firstName' => $row['first_name'],
        'lastName' => $row['last_name'],
        'hasApproved' => $hasApproved,
        'assessmentStatus' => $assessmentStatus,
        'assessmentId' => $assessmentId,
    ]);
} elseif ($role === 'guidance_counselor') {
    $email = trim($body['email'] ?? '');
    if (empty($email)) {
        jsonError('Email is required');
        exit;
    }
    $stmt = $pdo->prepare('SELECT id, email, first_name, last_name, password_hash FROM counselors WHERE email = ?');
    $stmt->execute([$email]);
    $row = $stmt->fetch();
    if (!$row || !password_verify($password, $row['password_hash'])) {
        jsonError('Invalid email or password');
        exit;
    }
    jsonSuccess([
        'counselorId' => (int) $row['id'],
        'firstName' => $row['first_name'],
        'lastName' => $row['last_name'],
    ]);
} else {
    jsonError('Invalid role');
}
