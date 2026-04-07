-- ============================================================
-- RIASEC Assessment System - MySQL Database Schema
-- Run this in phpMyAdmin to create the database and tables
-- ============================================================

CREATE DATABASE IF NOT EXISTS riasec_db;
USE riasec_db;

-- ------------------------------------------------------------
-- Users: Students (identified by student_id)
-- ------------------------------------------------------------
CREATE TABLE students (
    id INT AUTO_INCREMENT PRIMARY KEY,
    student_id VARCHAR(50) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ------------------------------------------------------------
-- Users: Guidance Counselors
-- ------------------------------------------------------------
CREATE TABLE counselors (
    id INT AUTO_INCREMENT PRIMARY KEY,
    email VARCHAR(150) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ------------------------------------------------------------
-- Personal Info (filled before each assessment)
-- ------------------------------------------------------------
CREATE TABLE personal_info (
    id INT AUTO_INCREMENT PRIMARY KEY,
    student_id VARCHAR(50) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100),
    middle_name VARCHAR(100),
    suffix VARCHAR(20),
    birthdate DATE NOT NULL,
    age INT NOT NULL,
    gender VARCHAR(50) NOT NULL,
    strand VARCHAR(150) NOT NULL,
    grade_level VARCHAR(20) NOT NULL,
    email VARCHAR(150) NOT NULL COMMENT 'School email for notifications',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE
);

-- ------------------------------------------------------------
-- RIASEC Assessment Questions (R, I, A, S, E, C)
-- ------------------------------------------------------------
CREATE TABLE questions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    question_text TEXT NOT NULL,
    riasec_type ENUM('R','I','A','S','E','C') NOT NULL,
    sort_order INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ------------------------------------------------------------
-- Assessments (one per student attempt)
-- ------------------------------------------------------------
CREATE TABLE assessments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    student_id VARCHAR(50) NOT NULL,
    pi_id INT NOT NULL,
    status ENUM('in_progress','submitted') DEFAULT 'in_progress',
    current_question INT DEFAULT 1,
    duration_seconds INT DEFAULT 0,
    started_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    submitted_at TIMESTAMP NULL,
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE,
    FOREIGN KEY (pi_id) REFERENCES personal_info(id) ON DELETE CASCADE
);

-- ------------------------------------------------------------
-- Assessment Answers (questionId -> score 1-5)
-- ------------------------------------------------------------
CREATE TABLE assessment_answers (
    id INT AUTO_INCREMENT PRIMARY KEY,
    assessment_id INT NOT NULL,
    question_id INT NOT NULL,
    score INT NOT NULL CHECK (score BETWEEN 1 AND 5),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY unique_assessment_question (assessment_id, question_id),
    FOREIGN KEY (assessment_id) REFERENCES assessments(id) ON DELETE CASCADE,
    FOREIGN KEY (question_id) REFERENCES questions(id) ON DELETE CASCADE
);

-- ------------------------------------------------------------
-- Assessment Results (RIASEC scores & recommendations)
-- ------------------------------------------------------------
CREATE TABLE assessment_results (
    id INT AUTO_INCREMENT PRIMARY KEY,
    assessment_id INT NOT NULL UNIQUE,
    status ENUM('pending_review','approved','rejected') DEFAULT 'pending_review',
    score_r DECIMAL(5,2) DEFAULT 0,
    score_i DECIMAL(5,2) DEFAULT 0,
    score_a DECIMAL(5,2) DEFAULT 0,
    score_s DECIMAL(5,2) DEFAULT 0,
    score_e DECIMAL(5,2) DEFAULT 0,
    score_c DECIMAL(5,2) DEFAULT 0,
    primary_type CHAR(1),
    secondary_type CHAR(1),
    tertiary_type CHAR(1),
    ai_analysis TEXT DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (assessment_id) REFERENCES assessments(id) ON DELETE CASCADE
);

-- ------------------------------------------------------------
-- Courses (for recommendations)
-- ------------------------------------------------------------
CREATE TABLE courses (
    id INT AUTO_INCREMENT PRIMARY KEY,
    course_code VARCHAR(20) NOT NULL,
    course_name VARCHAR(150) NOT NULL,
    description TEXT,
    riasec_types VARCHAR(10) NOT NULL COMMENT 'e.g. IA, SE, RC',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ------------------------------------------------------------
-- Course Recommendations (per result)
-- ------------------------------------------------------------
CREATE TABLE course_recommendations (
    id INT AUTO_INCREMENT PRIMARY KEY,
    result_id INT NOT NULL,
    course_id INT NOT NULL,
    rank_num INT NOT NULL,
    match_score DECIMAL(3,2),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (result_id) REFERENCES assessment_results(id) ON DELETE CASCADE,
    FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE
);

-- ------------------------------------------------------------
-- Counselor Feedback (approve/reject/modify)
-- ------------------------------------------------------------
CREATE TABLE counselor_feedback (
    id INT AUTO_INCREMENT PRIMARY KEY,
    assessment_id INT NOT NULL,
    counselor_id INT NOT NULL,
    action ENUM('approved','rejected','modified') NOT NULL,
    feedback_notes TEXT,
    rating INT CHECK (rating BETWEEN 1 AND 5),
    comment TEXT,
    modified_course_id INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (assessment_id) REFERENCES assessments(id) ON DELETE CASCADE,
    FOREIGN KEY (counselor_id) REFERENCES counselors(id) ON DELETE CASCADE,
    FOREIGN KEY (modified_course_id) REFERENCES courses(id) ON DELETE SET NULL
);

-- ------------------------------------------------------------
-- Indexes for performance
-- ------------------------------------------------------------
CREATE INDEX idx_assessments_status ON assessments(status);
CREATE INDEX idx_assessments_student ON assessments(student_id);
CREATE INDEX idx_results_status ON assessment_results(status);
CREATE INDEX idx_personal_info_student ON personal_info(student_id);

-- ------------------------------------------------------------
-- Seed: Sample RIASEC Questions (60 questions, 10 per type)
-- ------------------------------------------------------------
INSERT INTO questions (question_text, riasec_type, sort_order) VALUES
('I like to work on cars', 'R', 1),
('I like to do puzzles', 'I', 2),
('I am good at working independently', 'A', 3),
('I like to work in teams', 'S', 4),
('I am an ambitious person, I set goals for myself', 'E', 5),
('I like to organize things, (files, desks/offices)', 'C', 6),
('I like to build things', 'R', 7),
('I like to read about art and music', 'A', 8),
('I like to have clear instructions to follow', 'C', 9),
('I like to try to influence or persuade people', 'E', 10),
('I like to do experiments', 'I', 11),
('I like to teach or train people', 'S', 12),
('I like trying to help people solve their problems', 'S', 13),
('I like to take care of animals', 'R', 14),
('I wouldn''t mind working 8 hours per day in an office', 'C', 15),
('I like selling things', 'E', 16),
('I enjoy creative writing', 'A', 17),
('I enjoy science', 'I', 18),
('I am quick to take on new responsibilities', 'E', 19),
('I am interested in healing people', 'S', 20),
('I enjoy trying to figure out how things work', 'I', 21),
('I like putting things together or assembling things', 'R', 22),
('I am a creative person', 'A', 23),
('I pay attention to details', 'C', 24),
('I like to do filing or typing', 'C', 25),
('I like to analyze things (problems/situations)', 'I', 26),
('I like to play instruments or sing', 'A', 27),
('I enjoy learning about other cultures', 'S', 28),
('I would like to start my own business', 'E', 29),
('I like to cook', 'R', 30),
('I like acting in plays', 'A', 31),
('I am a practical person', 'R', 32),
('I like working with numbers or charts', 'I', 33),
('I like to get into discussions about issues', 'S', 34),
('I am good at keeping records of my work', 'C', 35),
('I like to lead', 'E', 36),
('I like working outdoors', 'R', 37),
('I would like to work in an office', 'C', 38),
('I''m good at math', 'I', 39),
('I like helping people', 'S', 40),
('I like to draw', 'A', 41),
('I like to give speeches', 'E', 42);

-- ------------------------------------------------------------
-- Seed: Sample Courses for recommendations
-- ------------------------------------------------------------
INSERT INTO courses (course_code, course_name, description, riasec_types) VALUES
-- R = Realistic
('BSAgr', 'Bachelor of Science in Agriculture', 'Agriculture, farming and environmental science', 'R'),
('BSC-CE', 'Bachelor of Science in Civil Engineering major in Construction Engineering', 'Construction and engineering', 'R'),
('BSC-CSE', 'Bachelor of Science in Civil Engineering major in Construction Structural Engineering', 'Construction and structural engineering', 'R'),
('BSIT', 'Bachelor of Science in Information Technology', 'Computers and information systems', 'R'),
-- I = Investigative
('CMed', 'College of Medicine', 'Medicine, surgery and health sciences', 'I'),
('BSBio', 'Bachelor of Science in Biology', 'Marine biology, zoology and life sciences', 'I'),
('BSMT', 'Bachelor of Science in Medical Technology / Medical Laboratories Science', 'Medicine and laboratory analysis', 'I'),
('BSPh', 'Bachelor of Science in Pharmacy', 'Chemistry and related medical fields', 'I'),
('BSRT', 'Bachelor of Science in Radiologic Technology', 'Medical technologies and health evaluation', 'I'),
('BSPsy', 'Bachelor of Science in Psychology', 'Human behavior, learning and mental processes', 'I'),
-- A = Artistic
('BSEMC', 'Bachelor of Science in Entertainment and Multimedia Computing', 'Communications, arts and multimedia', 'A'),
-- S = Social
('BSN', 'Bachelor of Science in Nursing', 'Patient care and nursing', 'S'),
('BECE', 'Bachelor of Early Childhood Education', 'Education and teaching for young children', 'S'),
('BEE', 'Bachelor of Elementary Education', 'Education and teaching for elementary students', 'S'),
('BSE-Eng', 'Bachelor of Science in Secondary Education major in English', 'Education and teaching in English', 'S'),
('BSE-Math', 'Bachelor of Science in Secondary Education major in Mathematics', 'Education and teaching in Mathematics', 'S'),
('BSE-Fil', 'Bachelor of Science in Secondary Education major in Filipino', 'Education and teaching in Filipino', 'S'),
('BSE-SS', 'Bachelor of Science in Secondary Education major in Social Studies', 'Education and teaching in Social Studies', 'S'),
('BTVTE', 'Bachelor of Technical -Vocational Teacher Education', 'Education and vocational training', 'S'),
('BSTM', 'Bachelor of Science in Tourism Management', 'Travel, hospitality and tourism', 'S'),
('BSSW', 'Bachelor of Science in Social Work', 'Counseling, public and human services', 'S'),
-- E = Enterprising
('CLaw', 'College of Law', 'Legal systems, law and advocacy', 'E'),
('BSBA-MM', 'Bachelor of Science in Business Administration major in Marketing Management', 'Marketing, sales and business', 'E'),
('BSBA-FM', 'Bachelor of Science in Business Administration major in Financial Management', 'Banking, finance and enterprising', 'E'),
('BSEnt', 'Bachelor of Science in Entrepreneurship', 'Business, trade and enterprising', 'E'),
('BSCrim', 'Bachelor of Science in Criminology', 'Law enforcement and public service', 'E'),
-- C = Conventional
('BSA', 'Bachelor of Science in Accountancy', 'Accounting, detail-oriented work and data', 'C'),
('BSMA', 'Bachelor of Science Management Accounting', 'Accounting and administrative data management', 'C'),
('BSBA-HR', 'Bachelor of Science in Business Administration major in Human Resource Management and Development', 'Administration and organizational records', 'C');

-- ------------------------------------------------------------
-- Seed: Demo users - Run setup/create_demo_users.php after import
-- to create users with proper password hashes (password: password123)
-- ------------------------------------------------------------
