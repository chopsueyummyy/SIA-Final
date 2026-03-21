-- Migration: Add email column to personal_info (for school email notifications)
-- Run this if you already have riasec_db and need to add the email column

USE riasec_db;

ALTER TABLE personal_info
ADD COLUMN email VARCHAR(150) NULL COMMENT 'School email for notifications' AFTER grade_level;

-- Make it NOT NULL after adding (optional - for new records)
-- ALTER TABLE personal_info MODIFY email VARCHAR(150) NOT NULL;
