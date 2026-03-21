<?php
require_once __DIR__ . '/config/database.php';

try {
    $pdo = getDb();
    
    $stmt = $pdo->query("DESCRIBE personal_info");
    $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
    
    echo "--- DESCRIBE personal_info ---\n";
    foreach ($rows as $r) {
        echo "{$r['Field']} | {$r['Type']} | {$r['Null']} | {$r['Key']} | {$r['Default']} \n";
    }

} catch (Exception $e) {
    echo "EXCEPTION CRASH: " . $e->getMessage() . "\n";
}
