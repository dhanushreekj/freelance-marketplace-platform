-- =============================================================
-- Freelance Marketplace Platform - MySQL schema
-- Run once:  mysql -u root -p < backend/schema.sql
-- =============================================================

CREATE DATABASE IF NOT EXISTS freelance_marketplace
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE freelance_marketplace;

-- ---------- Users & profiles ----------

CREATE TABLE IF NOT EXISTS users (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  name            VARCHAR(100) NOT NULL,
  email           VARCHAR(150) NOT NULL UNIQUE,
  password        VARCHAR(255) NOT NULL,              -- bcrypt hash
  role            ENUM('client', 'freelancer', 'admin') NOT NULL,
  is_active       TINYINT(1) NOT NULL DEFAULT 1,      -- 0 = blocked by admin
  wallet_balance  DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS freelancer_profiles (
  user_id             INT PRIMARY KEY,
  title               VARCHAR(150),
  bio                 TEXT,
  experience_years    INT NOT NULL DEFAULT 0,
  hourly_rate         DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  avg_rating          DECIMAL(3,2) NOT NULL DEFAULT 0.00,
  completed_projects  INT NOT NULL DEFAULT 0,
  resume_path         VARCHAR(255),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS client_profiles (
  user_id       INT PRIMARY KEY,
  company_name  VARCHAR(150),
  about         TEXT,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ---------- Skills ----------

CREATE TABLE IF NOT EXISTS skills (
  id    INT AUTO_INCREMENT PRIMARY KEY,
  name  VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS freelancer_skills (
  freelancer_id  INT NOT NULL,
  skill_id       INT NOT NULL,
  PRIMARY KEY (freelancer_id, skill_id),
  FOREIGN KEY (freelancer_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (skill_id) REFERENCES skills(id) ON DELETE CASCADE
);

-- ---------- Projects & bidding ----------

CREATE TABLE IF NOT EXISTS projects (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  client_id    INT NOT NULL,
  title        VARCHAR(200) NOT NULL,
  description  TEXT,
  budget       DECIMAL(12,2) NOT NULL,
  deadline     DATE,
  status       ENUM('open', 'assigned', 'in_progress', 'completed') NOT NULL DEFAULT 'open',
  progress     INT NOT NULL DEFAULT 0,                 -- 0-100 %
  created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (client_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_projects_status (status)
);

CREATE TABLE IF NOT EXISTS project_skills (
  project_id  INT NOT NULL,
  skill_id    INT NOT NULL,
  PRIMARY KEY (project_id, skill_id),
  FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
  FOREIGN KEY (skill_id) REFERENCES skills(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS bids (
  id             INT AUTO_INCREMENT PRIMARY KEY,
  project_id     INT NOT NULL,
  freelancer_id  INT NOT NULL,
  amount         DECIMAL(12,2) NOT NULL,
  delivery_days  INT NOT NULL,
  proposal       TEXT,
  status         ENUM('pending', 'accepted', 'rejected') NOT NULL DEFAULT 'pending',
  created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_one_bid_per_project (project_id, freelancer_id),
  FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
  FOREIGN KEY (freelancer_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS assigned_projects (
  id             INT AUTO_INCREMENT PRIMARY KEY,
  project_id     INT NOT NULL UNIQUE,
  freelancer_id  INT NOT NULL,
  bid_id         INT NOT NULL,
  assigned_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
  FOREIGN KEY (freelancer_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (bid_id) REFERENCES bids(id) ON DELETE CASCADE
);

-- ---------- Project lifecycle ----------

CREATE TABLE IF NOT EXISTS milestones (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  project_id   INT NOT NULL,
  title        VARCHAR(200) NOT NULL,
  description  TEXT,
  due_date     DATE,
  status       ENUM('pending', 'in_progress', 'done') NOT NULL DEFAULT 'pending',
  created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS reviews (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  project_id   INT NOT NULL,
  reviewer_id  INT NOT NULL,
  reviewee_id  INT NOT NULL,
  rating       TINYINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment      TEXT,
  created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_one_review_per_project (project_id, reviewer_id),
  FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
  FOREIGN KEY (reviewer_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (reviewee_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ---------- Wallet & escrow payments ----------

CREATE TABLE IF NOT EXISTS payments (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  project_id   INT NOT NULL UNIQUE,
  payer_id     INT NOT NULL,
  payee_id     INT NOT NULL,
  amount       DECIMAL(12,2) NOT NULL,
  status       ENUM('held', 'released') NOT NULL DEFAULT 'held',
  created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  released_at  DATETIME NULL,
  FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
  FOREIGN KEY (payer_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (payee_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS wallet_transactions (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  user_id     INT NOT NULL,
  type        ENUM('topup', 'escrow_hold', 'escrow_release') NOT NULL,
  amount      DECIMAL(12,2) NOT NULL,
  project_id  INT NULL,
  note        VARCHAR(255),
  created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE SET NULL
);

-- ---------- Communication ----------

CREATE TABLE IF NOT EXISTS messages (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  sender_id    INT NOT NULL,
  receiver_id  INT NOT NULL,
  project_id   INT NULL,
  content      TEXT NOT NULL,
  is_read      TINYINT(1) NOT NULL DEFAULT 0,
  created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (sender_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (receiver_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE SET NULL,
  INDEX idx_messages_pair (sender_id, receiver_id)
);

CREATE TABLE IF NOT EXISTS notifications (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  user_id     INT NOT NULL,
  message     VARCHAR(255) NOT NULL,
  is_read     TINYINT(1) NOT NULL DEFAULT 0,
  created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ---------- Portfolio & moderation ----------

CREATE TABLE IF NOT EXISTS portfolios (
  id             INT AUTO_INCREMENT PRIMARY KEY,
  freelancer_id  INT NOT NULL,
  title          VARCHAR(200) NOT NULL,
  description    TEXT,
  file_path      VARCHAR(255),
  created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (freelancer_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS reports (
  id                INT AUTO_INCREMENT PRIMARY KEY,
  reporter_id       INT NOT NULL,
  reported_user_id  INT NULL,
  project_id        INT NULL,
  reason            TEXT NOT NULL,
  status            ENUM('open', 'resolved') NOT NULL DEFAULT 'open',
  created_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (reporter_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (reported_user_id) REFERENCES users(id) ON DELETE SET NULL,
  FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE SET NULL
);

-- ---------- Starter skills (used by the seed scripts) ----------

INSERT IGNORE INTO skills (name) VALUES
  ('React'), ('Node.js'), ('MySQL'), ('JavaScript'), ('HTML/CSS'),
  ('Python'), ('Java'), ('Android'), ('Machine Learning'), ('Data Analysis'),
  ('UI/UX Design'), ('Graphic Design'), ('Content Writing'), ('SEO');
