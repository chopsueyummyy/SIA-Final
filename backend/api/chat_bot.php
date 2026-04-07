<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/ai.php';

$body = getJsonBody();
$history = $body['history'] ?? [];

if (empty($history)) {
    jsonError('Chat history is required');
    exit;
}

if (!defined('GEMINI_API_KEY') || empty(GEMINI_API_KEY)) {
    jsonError('AI service is not configured properly.');
    exit;
}

ignore_user_abort(true);
set_time_limit(60);

// Set strict system instructions
$systemPrompt = "You are the official Support Assistant for the SIA RIASEC Assessment System. "
              . "Your primary role is to help students navigate the application, explain how the personality test works, "
              . "and clarify the meaning of the 6 RIASEC personality types (Realistic, Investigative, Artistic, Social, Enterprising, Conventional). "
              . "Your answers must be in PLAIN TEXT only. DO NOT use Markdown, bolding (like ** or __), "
              . "or any other special formatting characters. Use simple, natural sentences. "
              . "You DO NOT process actual scores or provide test results—students must take the test for that. "
              . "CRITICAL RULE: You MUST refuse to answer ANY questions that are not directly related to this application, "
              . "the RIASEC framework, or course recommendations. If a student asks you to do their homework, solve math, "
              . "write an essay, or talk about general knowledge, you must politely decline and remind them you are only here to help with the RIASEC system. "
              . "Keep your answers encouraging, concise, and easy to read. Use short bullet points if helpful.";

// Gemini 2.5 API URL
$url = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=' . GEMINI_API_KEY;

// Format messages for Gemini API
$contents = [];
foreach ($history as $msg) {
    if (isset($msg['role']) && isset($msg['text'])) {
        // Map roles. Gemini requires 'user' or 'model'.
        $role = ($msg['role'] === 'user') ? 'user' : 'model';
        $contents[] = [
            'role' => $role,
            'parts' => [['text' => $msg['text']]]
        ];
    }
}

$data = [
    'systemInstruction' => [
        'parts' => [['text' => $systemPrompt]]
    ],
    'contents' => $contents
];

$ch = curl_init($url);
curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
curl_setopt($ch, CURLOPT_HTTPHEADER, ['Content-Type: application/json']);
curl_setopt($ch, CURLOPT_POST, true);
curl_setopt($ch, CURLOPT_POSTFIELDS, json_encode($data));
curl_setopt($ch, CURLOPT_SSL_VERIFYPEER, false);
curl_setopt($ch, CURLOPT_TIMEOUT, 20);

$result = curl_exec($ch);
$curlError = curl_error($ch);
curl_close($ch);

if ($result) {
    $json = json_decode($result, true);
    if (isset($json['candidates'][0]['content']['parts'][0]['text'])) {
        $aiResponse = $json['candidates'][0]['content']['parts'][0]['text'];
        jsonSuccess(['message' => $aiResponse]);
    } else {
        // Could be blocked or invalid format
        file_put_contents(__DIR__ . '/debug_chat.txt', "JSON Error: " . print_r($json, true) . "\n", FILE_APPEND);
        jsonError('The AI could not generate a response right now. Please try again.');
    }
} else {
    file_put_contents(__DIR__ . '/debug_chat.txt', "CURL Error: $curlError\n", FILE_APPEND);
    jsonError('Network error connecting to the AI service.');
}
