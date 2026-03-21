<?php
require_once __DIR__ . '/config/database.php';

try {
    $pdo = getDb();
    
    // Get the most recently submitted assessment that has a result
    $stmt = $pdo->query("SELECT assessment_id FROM assessment_results ORDER BY id DESC LIMIT 1");
    $rowId = $stmt->fetch();
    $assessmentId = (int)$rowId['assessment_id'];
    
    echo "Testing assessment ID: $assessmentId\n";
    
    $stmtA = $pdo->prepare("
        SELECT pi.email, pi.first_name, pi.last_name,
               ar.primary_type, ar.secondary_type, ar.tertiary_type,
               ar.score_r, ar.score_i, ar.score_a, ar.score_s, ar.score_e, ar.score_c
        FROM assessments a
        JOIN personal_info pi ON pi.id = a.pi_id
        JOIN assessment_results ar ON ar.assessment_id = a.id
        WHERE a.id = ?
    ");
    $stmtA->execute([$assessmentId]);
    
    $err = $stmtA->errorInfo();
    if ($err[0] !== '00000') {
        echo "SQL ERROR:\n";
        print_r($err);
    }
    
    $row = $stmtA->fetch(PDO::FETCH_ASSOC);
    echo "Row dump:\n";
    var_dump($row);

} catch (Exception $e) {
    echo "EXCEPTION CRASH: " . $e->getMessage() . "\n";
}
