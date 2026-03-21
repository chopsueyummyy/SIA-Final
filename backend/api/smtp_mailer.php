<?php
/**
 * Minimal SMTP client with STARTTLS + AUTH LOGIN.
 * Intended for low-volume transactional emails (e.g., approved results).
 */

function smtpSendMail(string $to, string $subject, string $body, string $from, string $fromName, string $replyTo): bool
{
    $host   = defined('SMTP_HOST') ? SMTP_HOST : '';
    $port   = defined('SMTP_PORT') ? (int) SMTP_PORT : 587;
    $user   = defined('SMTP_USER') ? SMTP_USER : '';
    $pass   = defined('SMTP_PASS') ? SMTP_PASS : '';
    $secure = defined('SMTP_SECURE') ? SMTP_SECURE : 'tls';

    if ($host === '' || $user === '' || $pass === '') {
        return false;
    }

    $socket = @stream_socket_client("tcp://{$host}:{$port}", $errno, $errstr, 15);
    if (!$socket) return false;
    stream_set_timeout($socket, 15);

    $read = function () use ($socket): string {
        $data = '';
        while (($line = fgets($socket, 515)) !== false) {
            $data .= $line;
            // multiline replies have '-' after the 3-digit status
            if (strlen($line) >= 4 && $line[3] !== '-') break;
        }
        return $data;
    };

    $write = function (string $cmd) use ($socket): void {
        fwrite($socket, $cmd . "\r\n");
    };

    $expect = function (string $resp, array $okPrefixes): bool {
        foreach ($okPrefixes as $p) {
            if (str_starts_with($resp, $p)) return true;
        }
        return false;
    };

    $banner = $read();
    if (!$expect($banner, ['220'])) { fclose($socket); return false; }

    $clientName = 'localhost';
    $write("EHLO {$clientName}");
    $ehlo1 = $read();
    if (!$expect($ehlo1, ['250'])) { fclose($socket); return false; }

    if ($secure === 'tls') {
        $write('STARTTLS');
        $startTls = $read();
        if (!$expect($startTls, ['220'])) { fclose($socket); return false; }

        $cryptoOk = @stream_socket_enable_crypto($socket, true, STREAM_CRYPTO_METHOD_TLS_CLIENT);
        if ($cryptoOk !== true && $cryptoOk !== 1) { fclose($socket); return false; }

        $write("EHLO {$clientName}");
        $ehlo2 = $read();
        if (!$expect($ehlo2, ['250'])) { fclose($socket); return false; }
    }

    // AUTH LOGIN
    $write('AUTH LOGIN');
    $auth1 = $read();
    if (!$expect($auth1, ['334'])) { fclose($socket); return false; }

    $write(base64_encode($user));
    $auth2 = $read();
    if (!$expect($auth2, ['334'])) { fclose($socket); return false; }

    $write(base64_encode($pass));
    $auth3 = $read();
    if (!$expect($auth3, ['235'])) { fclose($socket); return false; }

    // MAIL FROM / RCPT TO
    $fromEmail = $from;
    $write("MAIL FROM:<{$fromEmail}>");
    if (!$expect($read(), ['250'])) { fclose($socket); return false; }

    $write("RCPT TO:<{$to}>");
    if (!$expect($read(), ['250'])) { fclose($socket); return false; }

    $write('DATA');
    if (!$expect($read(), ['354'])) { fclose($socket); return false; }

    $headers = [];
    $headers[] = 'Date: ' . date('r');
    $headers[] = 'From: ' . $fromName . ' <' . $fromEmail . '>';
    $headers[] = 'Reply-To: ' . $replyTo;
    $headers[] = 'To: ' . $to;
    $headers[] = 'Subject: ' . $subject;
    $headers[] = 'MIME-Version: 1.0';
    $headers[] = 'Content-Type: text/plain; charset=UTF-8';
    $headers[] = 'Content-Transfer-Encoding: 8bit';

    $data = implode("\r\n", $headers) . "\r\n\r\n" . $body;
    // dot-stuffing
    $data = preg_replace("/\r\n\./", "\r\n..", $data);
    $write($data . "\r\n.");
    if (!$expect($read(), ['250'])) { fclose($socket); return false; }

    $write('QUIT');
    $read();
    fclose($socket);
    return true;
}

