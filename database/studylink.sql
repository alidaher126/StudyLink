CREATE TABLE IF NOT EXISTS users (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(254) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role ENUM('student', 'tutor', 'admin') NOT NULL,
    email_verified_at DATETIME NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS subjects (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS rooms (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    capacity INT UNSIGNED NOT NULL,
    CHECK (capacity > 0)
);

CREATE TABLE IF NOT EXISTS tutor_subjects (
    tutor_id INT UNSIGNED NOT NULL,
    subject_id INT UNSIGNED NOT NULL,
    PRIMARY KEY (tutor_id, subject_id),
    FOREIGN KEY (tutor_id) REFERENCES users(id),
    FOREIGN KEY (subject_id) REFERENCES subjects(id)
);

CREATE TABLE IF NOT EXISTS availability_slots (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    tutor_id INT UNSIGNED NOT NULL,
    subject_id INT UNSIGNED NOT NULL,
    room_id INT UNSIGNED NOT NULL,
    start_time DATETIME NOT NULL,
    end_time DATETIME NOT NULL,
    status ENUM('open', 'cancelled') DEFAULT 'open',

    FOREIGN KEY (tutor_id, subject_id)
        REFERENCES tutor_subjects(tutor_id, subject_id),
    FOREIGN KEY (room_id) REFERENCES rooms(id),

    CHECK (end_time > start_time)
);

CREATE TABLE IF NOT EXISTS reservations (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    student_id INT UNSIGNED NOT NULL,
    slot_id INT UNSIGNED NOT NULL,
    status ENUM('booked', 'cancelled') DEFAULT 'booked',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (student_id) REFERENCES users(id),
    FOREIGN KEY (slot_id) REFERENCES availability_slots(id),
    UNIQUE (student_id, slot_id)
);

CREATE TABLE IF NOT EXISTS sessions (
    token_hash CHAR(64) PRIMARY KEY,
    user_id INT UNSIGNED NOT NULL,
    expires_at DATETIME NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

CREATE TABLE IF NOT EXISTS email_verifications (
    email VARCHAR(254) PRIMARY KEY,
    code_hash VARCHAR(255) NOT NULL,
    expires_at DATETIME NOT NULL,
    attempts INT UNSIGNED DEFAULT 0
);

CREATE TABLE IF NOT EXISTS captcha_challenges (
    id CHAR(64) PRIMARY KEY,
    answer_hash VARCHAR(255) NOT NULL,
    purpose ENUM('login', 'register') NOT NULL,
    expires_at DATETIME NOT NULL,
    attempts INT UNSIGNED DEFAULT 0
);

INSERT IGNORE INTO subjects (name) VALUES
('Computer Architecture'),
('Operating Systems'),
('Machine Learning'),
('Mobile Application Development'),
('Database Systems'),
('Mathematics');

INSERT IGNORE INTO rooms (name, capacity) VALUES
('Room A', 10),
('Room B', 15),
('Room C', 20);