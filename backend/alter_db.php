<?php
require_once __DIR__ . '/config/database.php';
try {
    $pdo = getDb();
    $pdo->query("ALTER TABLE assessment_results ADD COLUMN ai_analysis TEXT DEFAULT NULL;");
    echo "Column added successfully";
} catch (Exception $e) {
    if (strpos($e->getMessage(), 'Duplicate column name') !== false) {
        echo "Column already exists";
    } else {
        echo "Error: " . $e->getMessage();
    }
}
