<?php
/**
 * Send RIASEC result approval email to student
 * Called internally when counselor approves
 */
if (file_exists(__DIR__ . '/../config/email.php')) {
    require_once __DIR__ . '/../config/email.php';
}
require_once __DIR__ . '/smtp_mailer.php';
function sendResultApprovalEmail(PDO $pdo, int $assessmentId): bool {
    $stmt = $pdo->prepare("
        SELECT pi.email, pi.first_name, pi.last_name,
               ar.primary_type, ar.secondary_type, ar.tertiary_type,
               ar.score_r, ar.score_i, ar.score_a, ar.score_s, ar.score_e, ar.score_c
        FROM assessments a
        JOIN personal_info pi ON pi.id = a.pi_id
        JOIN assessment_results ar ON ar.assessment_id = a.id
        WHERE a.id = ?
    ");
    $stmt->execute([$assessmentId]);
    $row = $stmt->fetch();
    if (!$row || empty($row['email'])) return false;

    $stmtRec = $pdo->prepare("
        SELECT c.course_name FROM course_recommendations cr
        JOIN courses c ON c.id = cr.course_id
        WHERE cr.result_id = (SELECT id FROM assessment_results WHERE assessment_id = ? LIMIT 1)
        ORDER BY cr.rank_num LIMIT 3
    ");
    $stmtRec->execute([$assessmentId]);
    $courses = $stmtRec->fetchAll(PDO::FETCH_COLUMN);

    $name = trim($row['first_name'] . ' ' . $row['last_name']);
    $types = $row['primary_type'] . ', ' . $row['secondary_type'] . ', ' . $row['tertiary_type'];
    
    $scoreDetails = "Realistic: {$row['score_r']}%\n"
                  . "Investigative: {$row['score_i']}%\n"
                  . "Artistic: {$row['score_a']}%\n"
                  . "Social: {$row['score_s']}%\n"
                  . "Enterprising: {$row['score_e']}%\n"
                  . "Conventional: {$row['score_c']}%";

    $courseList = implode("\n• ", array_merge([''], $courses));

    $subject = 'Your RIASEC Assessment Results Have Been Approved';
    $body = "Dear $name,\n\n"
        . "Your guidance counselor has approved your RIASEC career assessment results.\n\n"
        . "Your RIASEC Profile (Top 3): $types\n\n"
        . "Detailed Scores:\n$scoreDetails\n\n"
        . "Recommended Courses:\n$courseList\n\n"
        . "You can log in to the RIASEC Assessment System to view your full results and history.\n\n"
        . "Best regards,\n"
        . "Guidance Office";

    $fromName = defined('EMAIL_FROM_NAME') ? EMAIL_FROM_NAME : 'RIASEC Assessment';
    $from     = defined('EMAIL_FROM') ? EMAIL_FROM : 'noreply@school.edu';
    $replyTo  = defined('EMAIL_REPLY_TO') ? EMAIL_REPLY_TO : $from;

    if (defined('EMAIL_METHOD') && EMAIL_METHOD === 'smtp') {
        return smtpSendMail($row['email'], $subject, $body, $from, $fromName, $replyTo);
    }

    $headers = 'From: ' . $fromName . ' <' . $from . ">\r\n"
        . 'Reply-To: ' . $replyTo . "\r\n"
        . "Content-Type: text/plain; charset=UTF-8";
    return @mail($row['email'], $subject, $body, $headers);
}

function sendResultRejectionEmail(PDO $pdo, int $assessmentId, ?string $feedbackNotes = null): bool {
    $stmt = $pdo->prepare("
        SELECT pi.email, pi.first_name, pi.last_name
        FROM assessments a
        JOIN personal_info pi ON pi.id = a.pi_id
        WHERE a.id = ?
    ");
    $stmt->execute([$assessmentId]);
    $row = $stmt->fetch();
    if (!$row || empty($row['email'])) return false;

    $name = trim($row['first_name'] . ' ' . $row['last_name']);
    
    $subject = 'Your RIASEC Assessment Requires Retake / Was Rejected';
    $body = "Dear $name,\n\n"
        . "Your guidance counselor has reviewed your recent RIASEC career assessment.\n\n"
        . "Unfortunately, your results were rejected.\n"
        . ($feedbackNotes ? "Counselor Notes: $feedbackNotes\n\n" : "\n")
        . "Please log in to the RIASEC Assessment System to take the assessment again or schedule a meeting with your counselor.\n\n"
        . "Best regards,\n"
        . "Guidance Office";

    $fromName = defined('EMAIL_FROM_NAME') ? EMAIL_FROM_NAME : 'RIASEC Assessment';
    $from     = defined('EMAIL_FROM') ? EMAIL_FROM : 'noreply@school.edu';
    $replyTo  = defined('EMAIL_REPLY_TO') ? EMAIL_REPLY_TO : $from;

    if (defined('EMAIL_METHOD') && EMAIL_METHOD === 'smtp') {
        return smtpSendMail($row['email'], $subject, $body, $from, $fromName, $replyTo);
    }

    $headers = 'From: ' . $fromName . ' <' . $from . ">\r\n"
        . 'Reply-To: ' . $replyTo . "\r\n"
        . "Content-Type: text/plain; charset=UTF-8";
    return @mail($row['email'], $subject, $body, $headers);
}
