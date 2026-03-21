<?php
require_once __DIR__ . '/config/email.php';
require_once __DIR__ . '/api/smtp_mailer.php';

$to = 'kent.caballero@jmc.edu.ph';
$subject = 'Test RIASEC Email Configuration';
$body = 'If you are receiving this, the SMTP configuration is working correctly.';
$from = defined('EMAIL_FROM') ? EMAIL_FROM : 'noreply@school.edu';
$fromName = defined('EMAIL_FROM_NAME') ? EMAIL_FROM_NAME : 'RIASEC Assessment';
$replyTo = defined('EMAIL_REPLY_TO') ? EMAIL_REPLY_TO : $from;

echo "Attempting to send test email to $to using " . SMTP_HOST . "...\n";

// Remove spaces from the app password, just in case
if (defined('SMTP_PASS')) {
    echo "Using password (masked): " . substr(SMTP_PASS, 0, 4) . "********\n";
}

$success = smtpSendMail($to, $subject, $body, $from, $fromName, $replyTo);

if ($success) {
    echo "SUCCESS: The email was sent.\n";
} else {
    echo "ERROR: Failed to send the email. Check your SMTP credentials and settings.\n";
}
