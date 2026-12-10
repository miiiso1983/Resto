<?php
declare(strict_types=1);

if (PHP_SAPI !== 'cli' || $argc !== 3) {
    exit(1);
}
define('BASE_PATH', dirname(__DIR__));
spl_autoload_register(static function (string $class): void {
    if (str_starts_with($class, 'App\\')) {
        require BASE_PATH . '/app/' . str_replace('\\', '/', substr($class, 4)) . '.php';
    }
});

use App\Core\{App, Database, Tenant};

App::configure();
$organizations = [];
foreach (array_slice($argv, 1) as $slug) {
    if (!Tenant::select($slug)) {
        throw new RuntimeException('Missing active fixture: ' . $slug);
    }
    $organizations[] = Tenant::database();
}
if ($organizations[0]['user'] === $organizations[1]['user'] || $organizations[0]['name'] === $organizations[1]['name']
    || $organizations[0]['pass'] === $organizations[1]['pass']) {
    throw new RuntimeException('Fixtures must use distinct schemas and credentials');
}
foreach ($organizations as $i => $cfg) {
    $pdo = Database::open($cfg);
    $pdo->query('SELECT id FROM orders LIMIT 1');
    foreach ([$organizations[1 - $i]['name'] => 'orders', App::config('platform')['db']['name'] => 'organizations'] as $schema => $table) {
        if (!preg_match('/^resto_[a-z0-9_]+$/D', $schema)) {
            throw new RuntimeException('Expected a dedicated Resto schema');
        }
        try {
            $pdo->query("SELECT id FROM `$schema`.`$table` LIMIT 1");
            throw new RuntimeException('Unexpected MySQL access to ' . $schema);
        } catch (PDOException $error) {
            if (!in_array((int)($error->errorInfo[1] ?? 0), [1044, 1142], true)) {
                throw $error;
            }
        }
    }
}
echo "PASS MySQL accounts can access only their own organization schema\n";
