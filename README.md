# RIASEC Assessment System

A career assessment system based on the Holland Codes (RIASEC) with a Flutter frontend and PHP/MySQL backend.

## Getting Started

### Prerequisites
- PHP 7.4 or higher
- MySQL / MariaDB
- Flutter SDK
- A Gemini API Key (for AI features)
- A Gmail App Password (for email notifications)

### Backend Setup
1. **Database**: 
   - Import the schema from `backend/database/riasec_schema.sql` into your local MySQL server (using phpMyAdmin or a terminal).
2. **Configuration**:
   - Navigate to `backend/config/`.
   - Rename `database.php.example` to `database.php` and update your database credentials.
   - Rename `ai.php.example` to `ai.php` and paste your Gemini API key.
   - Rename `email.php.example` to `email.php` and paste your SMTP credentials.

### Frontend Setup
1. Run `flutter pub get` in the root directory.
2. Ensure your backend is running (e.g., via XAMPP or a local server) and updated in the app's API service files if necessary.
3. Run the app using `flutter run`.

## Security Note
Sensitive configuration files (`ai.php`, `database.php`, `email.php`) are ignored by Git to protect your private credentials. Always use the `.example` files as templates when setting up a new environment.
