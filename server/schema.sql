CREATE DATABASE IF NOT EXISTS kayuah
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE kayuah;

CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  email VARCHAR(180) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS activities (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  title VARCHAR(180) NOT NULL,
  sport_type VARCHAR(40) NOT NULL,
  start_time DATETIME NOT NULL,
  duration_seconds INT NOT NULL DEFAULT 0,
  distance_meters DOUBLE NOT NULL DEFAULT 0,
  avg_speed_kmh DOUBLE NOT NULL DEFAULT 0,
  max_speed_kmh DOUBLE NOT NULL DEFAULT 0,
  elevation_gain_meters DOUBLE NOT NULL DEFAULT 0,
  stopped_seconds INT NOT NULL DEFAULT 0,
  source VARCHAR(40) NOT NULL DEFAULT 'manual',
  points_json LONGTEXT NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_activities_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS offline_maps (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  area_id VARCHAR(120) NOT NULL,
  name VARCHAR(180) NOT NULL,
  detail VARCHAR(255) NOT NULL,
  size_mb DOUBLE NOT NULL DEFAULT 0,
  downloaded_at DATETIME NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_offline_user_area (user_id, area_id),
  CONSTRAINT fk_offline_maps_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS user_follows (
  id INT AUTO_INCREMENT PRIMARY KEY,
  follower_id INT NOT NULL,
  following_id INT NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_user_follow (follower_id, following_id),
  CONSTRAINT fk_follow_follower
    FOREIGN KEY (follower_id) REFERENCES users(id)
    ON DELETE CASCADE,
  CONSTRAINT fk_follow_following
    FOREIGN KEY (following_id) REFERENCES users(id)
    ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS user_messages (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  type VARCHAR(40) NOT NULL DEFAULT 'info',
  title VARCHAR(180) NOT NULL,
  body TEXT NOT NULL,
  is_read TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_messages_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE
);
