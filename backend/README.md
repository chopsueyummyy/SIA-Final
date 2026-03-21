# RIASEC Backend - PHP + MySQL Setup

This backend connects the Flutter app to a MySQL database via PHP. Use XAMPP, WAMP, or any PHP/MySQL stack.

## 1. Prerequisites

- PHP 7.4+ (with PDO MySQL extension)
- MySQL 5.7+ or MariaDB
- Web server (Apache with mod_rewrite, or PHP built-in server)

## 2. Setup Steps

### Step 1: Copy Backend to Web Root

Copy the `backend` folder to your web server so the API is at `http://localhost/riasec_app/`.

**Example (XAMPP):**
- Copy the whole `backend` folder to `C:\xampp\htdocs\riasec_app\`
- Or: rename `backend` to `riasec_app` and move it into `htdocs`

Your structure should look like:
```
htdocs/riasec_app/
├── api/           (login.php, get_questions.php, etc.)
├── config/        (database.php)
├── database/      (riasec_schema.sql)
└── setup/         (create_demo_users.php)
```

**API location:** The PHP files are in the `api/` subfolder. The Flutter app's `baseUrl` in `lib/services/api_service.dart` must be:

```dart
static const String baseUrl = 'http://localhost/riasec_app/api';
```

### Step 2: Configure Database

Edit `config/database.php` and set your MySQL credentials:

```php
define('DB_HOST', 'localhost');
define('DB_NAME', 'riasec_db');
define('DB_USER', 'root');      // Your MySQL username
define('DB_PASS', '');          // Your MySQL password
```

### Step 3: Create Database and Tables

1. Open **phpMyAdmin** (e.g. http://localhost/phpmyadmin)
2. Create a new database named `riasec_db` (or run the SQL file)
3. Import `database/riasec_schema.sql`:
   - Select `riasec_db`
   - Go to **Import**
   - Choose `riasec_schema.sql`
   - Click **Go**

### Step 4: Create Demo Users

Run the setup script to create demo users with proper password hashes:

**From command line:**
```bash
cd C:\xampp\htdocs\riasec_app
php setup/create_demo_users.php
```

**Or in browser:**
```
http://localhost/riasec_app/setup/create_demo_users.php
```

Demo credentials:
| Role     | Login              | Password    |
|----------|--------------------|-------------|
| Student  | 2024-001           | password123 |
| Student  | 2024-002           | password123 |
| Counselor| counselor@school.edu | password123 |

### Step 5: Configure Flutter App

Update `lib/services/api_service.dart` so the base URL points to your backend API folder:

```dart
static const String baseUrl = 'http://localhost/riasec_app/api';
```

For mobile/network testing, use your machine's IP (e.g. `http://192.168.1.100/riasec_app/api`) instead of `localhost`.

The Flutter app expects the PHP files to be directly under `riasec_app/` (e.g. `riasec_app/login.php`), so place the `api/` contents in the `riasec_app/` root, or add an `.htaccess` rewrite, or update the Flutter base URL to `http://localhost/riasec_app/api`.

## 3. API Endpoints

| Endpoint | Method | Purpose |
|----------|--------|---------|
| login.php | POST | Student/Counselor login |
| save_personal_info.php | POST | Save student personal info |
| start_assessment.php | POST | Start new assessment |
| get_questions.php | GET | Get RIASEC questions |
| update_live_session.php | POST | Update progress during assessment |
| submit_assessment.php | POST | Submit answers, compute results |
| get_results.php | GET | Get assessment results |
| get_live_sessions.php | GET | Counselor: active assessments |
| get_pending_approvals.php | GET | Counselor: pending reviews |
| submit_feedback.php | POST | Counselor: approve/reject |
| get_student_records.php | GET | Counselor: filtered records |
| get_dashboard_stats.php | GET | Counselor: dashboard stats |

## 4. Email (Result Notifications)

When a counselor approves results, the student receives an email at their **school email** (collected in the personal info form).

- Edit `config/email.php` to set the sender email and SMTP credentials.
- This project supports two methods:
  - `EMAIL_METHOD=mail` (uses PHP `mail()`; often unreliable on local machines)
  - `EMAIL_METHOD=smtp` (recommended; uses Gmail SMTP with STARTTLS + App Password)
- **Gmail SMTP requirement:** enable 2FA on the Gmail account and generate a Google **App Password**. Paste that App Password into `SMTP_PASS`.
- **Migration:** If you already have the database, run `database/add_email_to_personal_info.sql` to add the email column.

## 5. Troubleshooting

- **404 on API calls:** Ensure PHP files are in the correct path and the base URL in Flutter matches.
- **CORS errors:** The `api/cors.php` sets `Access-Control-Allow-Origin: *`. For production, restrict this.
- **"Could not connect to server":** Check PHP/MySQL are running. Test: `http://localhost/riasec_app/api/get_questions.php`
- **Login fails:** Run `setup/create_demo_users.php` to create users with correct password hashes.
- **Empty results:** Import `riasec_schema.sql` to create tables and seed questions/courses.
