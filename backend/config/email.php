<?php
/**
 * Email configuration for result notifications
 * Gmail SMTP setup (recommended for local/dev)
 *
 * IMPORTANT:
 * - For Gmail SMTP you MUST use a Google "App Password" (requires 2FA enabled).
 * - Do NOT use your normal Gmail password.
 */

// From / Reply-To
define('EMAIL_FROM', 'kent.caballero@jmc.edu.ph');
define('EMAIL_REPLY_TO', 'kent.caballero@jmc.edu.ph');
define('EMAIL_FROM_NAME', 'RIASEC Assessment');

// Method: 'smtp' or 'mail'
define('EMAIL_METHOD', 'smtp');

// SMTP (Gmail)
define('SMTP_HOST', 'smtp.gmail.com');
define('SMTP_PORT', 587);
define('SMTP_SECURE', 'tls'); // 'tls' (STARTTLS) on 587, or 'ssl' on 465
define('SMTP_USER', 'kent.caballero@jmc.edu.ph');
define('SMTP_PASS', 'pnrazlzslswlpyow'); // <-- Paste your 16-character Gmail App Password here
