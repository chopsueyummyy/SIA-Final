<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/database.php';

$pdo = getDb();
$stmt = $pdo->query('SELECT id, question_text, riasec_type FROM questions ORDER BY sort_order, id');
$rows = $stmt->fetchAll();
$questions = array_map(function ($r) {
    return [
        'id' => (int) $r['id'],
        'question' => $r['question_text'],
        'category' => $r['riasec_type'],
        'options' => ['Strongly Disagree', 'Disagree', 'Neutral', 'Agree', 'Strongly Agree'],
    ];
}, $rows);
jsonSuccess(['questions' => $questions]);
