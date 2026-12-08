-- 001 - Security tables and columns (TP3 exercise 08)
-- Applied by: npm run setup-db   (safe to run several times)

-- Server-side sessions. `id` = SHA-256 of the random session id inside the token.
CREATE TABLE IF NOT EXISTS `sessions` (
  `id` varchar(64) NOT NULL,
  `user_id` int(11) NOT NULL,
  `user_agent` varchar(255) DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `last_used_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `expires_at` datetime NOT NULL,
  `revoked` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `sessions_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- sessions created by the previous version stored the raw id: invalidate them
DELETE FROM `sessions`;

-- Account lockout after repeated failed logins (survives server restarts)
ALTER TABLE `users`
  ADD COLUMN IF NOT EXISTS `failed_login_count` int(11) NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS `locked_until` datetime DEFAULT NULL;

-- Audit trail (the API account may only INSERT and SELECT here)
CREATE TABLE IF NOT EXISTS `audit_logs` (
  `id` bigint(20) NOT NULL AUTO_INCREMENT,
  `user_id` int(11) DEFAULT NULL,
  `action` varchar(50) NOT NULL,
  `entity` varchar(50) DEFAULT NULL,
  `entity_id` int(11) DEFAULT NULL,
  `details` text DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `user_id` (`user_id`),
  KEY `action` (`action`),
  KEY `created_at` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Defence in depth: the database itself refuses impossible values,
-- even if a bug in the API let them through.
ALTER TABLE `products`
  ADD CONSTRAINT IF NOT EXISTS `chk_products_price` CHECK (`price` >= 0),
  ADD CONSTRAINT IF NOT EXISTS `chk_products_quantity` CHECK (`quantity` >= 0);

ALTER TABLE `order_items`
  ADD CONSTRAINT IF NOT EXISTS `chk_order_items_quantity` CHECK (`quantity` > 0),
  ADD CONSTRAINT IF NOT EXISTS `chk_order_items_price` CHECK (`unit_price` >= 0);
