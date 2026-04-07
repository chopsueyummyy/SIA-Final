<?php
require_once __DIR__ . '/config/database.php';
$pdo = getDb();
$stmt = $pdo->query("SELECT id, assessment_id, score_r, score_i, score_a, score_s, score_e, score_c, ai_analysis FROM assessment_results ORDER BY id DESC LIMIT 5");
$results = $stmt->fetchAll();
print_r($results);
