<?php
namespace App\Core;

use PDO;

final class SharedProvisioning
{
    public static function run(bool $initialize): void
    {
        if (PHP_SAPI !== 'cli' || !Tenant::shared()) {
            throw new \LogicException('Shared-schema provisioning requires CLI mode');
        }
        $pdo = Tenant::registry();
        if ($initialize) {
            foreach (MigrationRunner::splitStatements(file_get_contents(BASE_PATH . '/platform/schema.sql')) as $statement) {
                $pdo->exec($statement);
            }
            echo "Shared registry initialized.\n";
            return;
        }
        if (!(int)$pdo->query("SELECT GET_LOCK(CONCAT('resto.provision:', DATABASE()), 0)")->fetchColumn()) {
            throw new \RuntimeException('Another Resto provisioning process is running');
        }
        $blueprint = MigrationRunner::splitStatements(file_get_contents(BASE_PATH . '/platform/shared-template.sql'));
        $pending = $pdo->query("SELECT id, slug FROM organizations WHERE status='pending' ORDER BY id")->fetchAll();
        foreach ($pending as $row) {
            self::createNamespace($pdo, $row, $blueprint);
        }
    }

    private static function createNamespace(PDO $pdo, array $row, array $blueprint): void
    {
        $name = 'resto_t_' . bin2hex(random_bytes(6));
        $prefix = $name . '_';
        $created = [];
        $pdo->exec('SET SESSION FOREIGN_KEY_CHECKS = 0');
        try {
            foreach ($blueprint as $statement) {
                $statement = preg_replace('/`__resto_template__([a-zA-Z0-9_]+)`/',
                    '`' . $prefix . '$1`', $statement);
                if (!preg_match('/^(CREATE TABLE|INSERT INTO) `(' . $prefix . '[a-z0-9_]+)`/i', $statement, $match)) {
                    throw new \RuntimeException('Unexpected shared schema template statement');
                }
                $pdo->exec($statement);
                if (strtoupper($match[1]) === 'CREATE TABLE') {
                    $created[] = $match[2];
                }
            }
            $update = $pdo->prepare("UPDATE organizations SET db_name=?, status='ready' WHERE id=? AND status='pending'");
            $update->execute([$name, $row['id']]);
            if ($update->rowCount() !== 1) {
                throw new \RuntimeException('Organization changed while provisioning');
            }
            echo $row['slug'] . " ready\n";
        } catch (\Throwable $e) {
            foreach (array_reverse($created) as $table) {
                $pdo->exec("DROP TABLE `$table`");
            }
            throw $e;
        } finally {
            $pdo->exec('SET SESSION FOREIGN_KEY_CHECKS = 1');
        }
    }
}
