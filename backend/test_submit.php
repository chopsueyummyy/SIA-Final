<?php
require_once __DIR__ . '/config/database.php';
require_once __DIR__ . '/config/ai.php';

$pdo = getDb();
$resultId = 16; // George's actual resultId
$primary = 'S';
$secondary = 'I';
$tertiary = 'R';
$scoresText = "R: 71%, I: 77%, A: 42%, S: 82%, E: 57%, C: 77%";
$coursesText = "Bachelor of Science in Nursing, Bachelor of Early Childhood Education, Bachelor of Elementary Education";

$prompt = "You are an expert, encouraging career guidance counselor. A student just completed the RIASEC personality test. "
        . "Their scores are: $scoresText. Their dominant trait code is $primary$secondary$tertiary. "
        . "Based on these exact scores, the system has recommended the following college degree programs: $coursesText. "
        . "Write a 2-paragraph personalized analysis addressing the student directly. Explain exactly why their specific score breakdown makes them a great fit for these recommended courses. Be highly encouraging and insightful, but concise.";

$url = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=' . GEMINI_API_KEY;
$data = [
    'contents' => [['parts' => [['text' => $prompt]]]]
];

$ch = curl_init($url);
curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
curl_setopt($ch, CURLOPT_HTTPHEADER, ['Content-Type: application/json']);
curl_setopt($ch, CURLOPT_POST, true);
curl_setopt($ch, CURLOPT_POSTFIELDS, json_encode($data));
curl_setopt($ch, CURLOPT_SSL_VERIFYPEER, false);
curl_setopt($ch, CURLOPT_TIMEOUT, 15);

$result = curl_exec($ch);
$curlError = curl_error($ch);
curl_close($ch);

if ($result) {
    echo "CURL OK\n";
    $json = json_decode($result, true);
    if (isset($json['candidates'][0]['content']['parts'][0]['text'])) {
        $aiAnalysis = $json['candidates'][0]['content']['parts'][0]['text'];
        echo "AI Analysis Generated:\n$aiAnalysis\n";
        
        $updAi = $pdo->prepare('UPDATE assessment_results SET ai_analysis = ? WHERE id = ?');
        $updAi->execute([$aiAnalysis, $resultId]);
        echo "Database updated.\n";
    } else {
        echo "JSON Error:\n";
        print_r($json);
    }
} else {
    echo "CURL Error: " . $curlError . "\n";
}
