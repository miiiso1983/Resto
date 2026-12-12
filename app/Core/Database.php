<?php
namespace App\Core;

use PDO;

/**
 * طبقة الاتصال بقاعدة البيانات (Singleton PDO)
 */
class Database
{
    private static ?PDO $instance = null;
    private static ?SharedSchema $sharedSchema = null;

    public static function connect(): PDO
    {
        if (self::$instance === null) {
            $cfg = Tenant::enabled() && (PHP_SAPI !== 'cli' || Tenant::slug() !== null) ? Tenant::database() : App::config('db');
            self::$instance = self::open($cfg);
            $prefix = Tenant::tablePrefix();
            if ($prefix !== null) {
                self::$sharedSchema = new SharedSchema(self::$instance, $prefix);
            }
        }
        return self::$instance;
    }

    public static function open(array $cfg): PDO
    {
        $server = isset($cfg['socket'])
            ? 'unix_socket=' . $cfg['socket']
            : sprintf('host=%s;port=%d', $cfg['host'], $cfg['port']);
        $schema = isset($cfg['name']) ? ';dbname=' . $cfg['name'] : '';
        $options = [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
            PDO::MYSQL_ATTR_MULTI_STATEMENTS => false,
        ];
        if (isset($cfg['tls_ca'])) {
            if (isset($cfg['socket']) || !is_file($cfg['tls_ca']) || !is_readable($cfg['tls_ca'])) {
                throw new \InvalidArgumentException('MySQL TLS requires a TCP endpoint and readable CA file');
            }
            $options[PDO::MYSQL_ATTR_SSL_CA] = $cfg['tls_ca'];
            $options[PDO::MYSQL_ATTR_SSL_VERIFY_SERVER_CERT] = true;
        }
        $pdo = new PDO('mysql:' . $server . $schema . ';charset=' . ($cfg['charset'] ?? 'utf8mb4'),
            $cfg['user'], $cfg['pass'], $options);
        if (isset($cfg['tls_ca']) && !$pdo->query("SHOW SESSION STATUS LIKE 'Ssl_cipher'")->fetchColumn(1)) {
            throw new \RuntimeException('MySQL did not negotiate TLS');
        }
        $pdo->exec("SET time_zone = '+03:00'");
        return $pdo;
    }

    public static function useCliConnection(?PDO $connection): void
    {
        if (PHP_SAPI !== 'cli') {
            throw new \LogicException('CLI connection required');
        }
        self::$instance = $connection;
        self::$sharedSchema = null;
    }

    public static function query(string $sql, array $params = []): \PDOStatement
    {
        $pdo = self::connect();
        $stmt = $pdo->prepare(self::$sharedSchema?->rewrite($sql) ?? $sql);
        $stmt->execute($params);
        return $stmt;
    }

    public static function columnExists(string $table, string $column): bool
    {
        $pdo = self::connect();
        if (self::$sharedSchema) {
            $table = self::$sharedSchema->table($table);
            if ($table === null) {
                return false;
            }
        }
        $stmt = $pdo->prepare('SELECT 1 FROM information_schema.COLUMNS
            WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND COLUMN_NAME = ? LIMIT 1');
        $stmt->execute([$table, $column]);
        return (bool)$stmt->fetchColumn();
    }

    public static function lastInsertId(): string
    {
        return self::connect()->lastInsertId();
    }

    public static function beginTransaction(): void { self::connect()->beginTransaction(); }
    public static function commit(): void { self::connect()->commit(); }
    public static function rollBack(): void
    {
        if (self::connect()->inTransaction()) {
            self::connect()->rollBack();
        }
    }
}
