<?php
/**
 * Run this once to create demo users with proper password hashes.
 * Usage: php create_demo_users.php
 * Or run in browser: http://localhost/riasec_app/setup/create_demo_users.php
 */
require_once __DIR__ . '/../config/database.php';

$password = 'password123';
$hash = password_hash($password, PASSWORD_BCRYPT);

$pdo = getDb();
$pdo->exec('DELETE FROM students WHERE student_id IN ("2024-001", "2024-002")');
$pdo->exec('DELETE FROM counselors WHERE email = "counselor@school.edu"');

$stmt = $pdo->prepare('INSERT INTO students (student_id, password_hash, first_name, last_name) VALUES (?, ?, ?, ?)');
$stmt->execute(['2024-001', $hash, 'John', 'Doe']);
$stmt->execute(['2024-002', $hash, 'Jane', 'Smith']);

$stmt = $pdo->prepare('INSERT INTO counselors (email, password_hash, first_name, last_name) VALUES (?, ?, ?, ?)');
$stmt->execute(['counselor@school.edu', $hash, 'Guidance', 'Counselor']);

echo "Demo users created.\n";
echo "Student: 2024-001 / $password\n";
echo "Student: 2024-002 / $password\n";
echo "Counselor: counselor@school.edu / $password\n";
