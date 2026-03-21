<?php
/**
 * Helper functions for API responses
 */
function jsonSuccess(array $data = []): void {
    echo json_encode(array_merge(['status' => 'success'], $data));
}

function jsonError(string $message): void {
    echo json_encode(['status' => 'error', 'message' => $message]);
}

function getJsonBody(): array {
    $raw = file_get_contents('php://input');
    $decoded = json_decode($raw, true);
    return is_array($decoded) ? $decoded : [];
}
