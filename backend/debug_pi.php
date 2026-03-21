<?php
require_once __DIR__ . '/config/database.php';

try {
    $pdo = getDb();
    
    $stmt = $pdo->query("SELECT id, first_name, email FROM personal_info");
    $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
    
    echo "--- ALL PERSONAL INFO ROWS ---\n";
    foreach ($rows as $r) {
        $email = $r['email'] ?? 'NULL';
        echo "ID: {$r['id']} | Name: {$r['first_name']} | Email: {$email}\n";
    }

} catch (Exception $e) {
    echo "EXCEPTION CRASH: " . $e->getMessage() . "\n";
}
