USE `gravit`;

SET @col_balance := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = 'gravit' AND TABLE_NAME = 'users' AND COLUMN_NAME = 'balance');
SET @sql_balance := IF(@col_balance = 0, 'ALTER TABLE `users` ADD COLUMN `balance` INT NOT NULL DEFAULT 0;', 'SELECT 1;');
PREPARE stmt_balance FROM @sql_balance;
EXECUTE stmt_balance;
DEALLOCATE PREPARE stmt_balance;

SET @col_tg := (SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = 'gravit' AND TABLE_NAME = 'users' AND COLUMN_NAME = 'telegram_id');
SET @sql_tg := IF(@col_tg = 0, 'ALTER TABLE `users` ADD COLUMN `telegram_id` BIGINT DEFAULT NULL UNIQUE;', 'SELECT 1;');
PREPARE stmt_tg FROM @sql_tg;
EXECUTE stmt_tg;
DEALLOCATE PREPARE stmt_tg;

CREATE TABLE IF NOT EXISTS `donate_transactions` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `username` VARCHAR(64) NOT NULL,
    `amount` INT NOT NULL,
    `stars_amount` INT NOT NULL,
    `telegram_payment_id` VARCHAR(128) NOT NULL UNIQUE,
    `telegram_id` BIGINT NOT NULL,
    `status` VARCHAR(32) NOT NULL DEFAULT 'COMPLETED',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_username` (`username`),
    INDEX `idx_telegram_id` (`telegram_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
