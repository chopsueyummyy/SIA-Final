<?php
require_once __DIR__ . '/config/ai.php';

$aiAnalysis = null;
if (defined('GEMINI_API_KEY') && !empty(GEMINI_API_KEY)) {
    $scoresText = "R: 80%, I: 20%, A: 10%, S: 50%, E: 15%, C: 20%";
    $coursesText = "BS Information Technology, BS Agriculture";
    
    $prompt = "You are an expert, encouraging career guidance counselor. A student just completed the RIASEC personality test. "
            . "Their scores are: $scoresText. Their dominant trait code is R S I. "
            . "Based on these exact scores, the system has recommended the following college degree programs: $coursesText. "
            . "Write a 2-paragraph personalized analysis addressing the student directly. Explain exactly why their specific score breakdown makes them a great fit for these recommended courses. Be highly encouraging and insightful, but concise.";

    $url = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=' . GEMINI_API_KEY;
    $data = [
        'contents' => [
            ['parts' => [['text' => $prompt]]]
        ]
    ];
    $options = [
        'http' => [
            'header'  => "Content-type: application/json\r\n",
            'method'  => 'POST',
            'content' => json_encode($data)
        ]
    ];
    $context  = stream_context_create($options);
    $result = @file_get_contents($url, false, $context);
    
    if ($result) {
        $json = json_decode($result, true);
        if (isset($json['candidates'][0]['content']['parts'][0]['text'])) {
            $aiAnalysis = $json['candidates'][0]['content']['parts'][0]['text'];
            echo "Success!\n\n";
            echo $aiAnalysis;
        } else {
            echo "JSON Error: \n";
            print_r($json);
        }
    } else {
        echo "Failed to connect to Gemini API.";
    }
} else {
    echo "API Key not defined.";
}
