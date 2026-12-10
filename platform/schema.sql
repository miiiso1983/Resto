CREATE TABLE IF NOT EXISTS organizations (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    slug VARCHAR(30) CHARACTER SET ascii COLLATE ascii_bin NOT NULL UNIQUE,
    name VARCHAR(120) NOT NULL,
    kind ENUM('restaurant','chain') NOT NULL,
    status ENUM('pending','ready','active','suspended') NOT NULL DEFAULT 'pending',
    auth_version BIGINT UNSIGNED NOT NULL DEFAULT 1,
    db_name VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin UNIQUE,
    db_secret VARCHAR(180),
    primary_color CHAR(7) NOT NULL DEFAULT '#49233f',
    accent_color CHAR(7) NOT NULL DEFAULT '#d89b73',
    logo_mime VARCHAR(30),
    logo MEDIUMBLOB,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS manager_invites (
    digest CHAR(64) CHARACTER SET ascii COLLATE ascii_bin PRIMARY KEY,
    organization_id BIGINT UNSIGNED NOT NULL,
    username VARCHAR(50) NOT NULL,
    expires_at DATETIME NOT NULL,
    redeemed_at DATETIME,
    FOREIGN KEY (organization_id) REFERENCES organizations(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
