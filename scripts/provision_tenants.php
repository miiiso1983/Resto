<?php
declare(strict_types=1);

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

define('BASE_PATH', dirname(__DIR__));
spl_autoload_register(static function (string $class): void {
    if (str_starts_with($class, 'App\\')) {
        require BASE_PATH . '/app/' . str_replace('\\', '/', substr($class, 4)) . '.php';
    }
});

use App\Core\{App, Database, MigrationRunner, SharedProvisioning, Tenant};

App::configure();
if (Tenant::shared()) {
    $command = $argv[1] ?? '';
    if (!in_array($command, ['', '--init'], true)) {
        throw new RuntimeException('Shared-schema upgrades require a versioned shared migration');
    }
    SharedProvisioning::run($command === '--init');
    exit;
}
$provision = require BASE_PATH . '/config/provision.local.php';
$admin = Database::open($provision);
$registryName = App::config('platform')['db']['name'];
if (!preg_match('/^resto_[a-z0-9_]+$/D', $registryName)) {
    throw new RuntimeException('Expected a dedicated Resto registry');
}
if (($argv[1] ?? '') === '--init') {
    $admin->exec("CREATE DATABASE IF NOT EXISTS `$registryName` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci");
    $admin->exec("USE `$registryName`");
    foreach (MigrationRunner::splitStatements(file_get_contents(BASE_PATH . '/platform/schema.sql')) as $statement) {
        $admin->exec($statement);
    }
    echo "Registry initialized.\n";
    exit;
}

$registry = Tenant::registry();
if (!(int)$registry->query("SELECT GET_LOCK('resto_provision_organizations', 0)")->fetchColumn()) {
    fwrite(STDERR, "An organization provisioning run is already in progress.\n");
    exit(1);
}

$failed = false;
$server = App::config('platform')['tenant_server'];
$host = $provision['account_host'] ?? 'localhost';
if ($host !== 'localhost' && !filter_var($host, FILTER_VALIDATE_IP)) {
    throw new RuntimeException('Expected localhost or an explicit MySQL client IP');
}
$requireTls = isset($server['tls_ca']) ? ' REQUIRE SSL' : '';
$upgrade = ($argv[1] ?? '') === '--upgrade';
$filter = $upgrade ? "status <> 'pending'" : "status = 'pending'";
foreach ($registry->query("SELECT id, slug, db_name FROM organizations WHERE $filter ORDER BY id")->fetchAll() as $row) {
    $id = (int)$row['id'];
    try {
        $name = $row['db_name'];
        if ($name === null && !$upgrade) {
            $name = 'resto_org_' . bin2hex(random_bytes(10));
            $registry->prepare('UPDATE organizations SET db_name = ? WHERE id = ?')->execute([$name, $id]);
        }
        if (!$name || !preg_match('/^resto_org_[a-z0-9]{1,20}$/D', $name)) {
            throw new RuntimeException('Invalid organization schema name');
        }
        if (!$upgrade) {
            $admin->exec("CREATE DATABASE IF NOT EXISTS `$name` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci");
        }
        $admin->exec("USE `$name`");
        Database::useCliConnection($admin);
        foreach (MigrationRunner::pending() as $file) {
            $result = MigrationRunner::runFile($file);
            if ($result['status'] === 'failed') {
                throw new RuntimeException(basename($file) . ' ' . $result['error']);
            }
        }
        if ($upgrade) {
            echo $row['slug'] . " schema up to date\n";
            continue;
        }
        $password = bin2hex(random_bytes(24));
        $account = "'$name'@'$host'";
        $admin->exec("CREATE USER IF NOT EXISTS $account IDENTIFIED BY '$password'");
        $admin->exec("ALTER USER $account IDENTIFIED BY '$password'$requireTls");
        $grantName = (int)$admin->query('SELECT @@partial_revokes')->fetchColumn()
            ? $name : str_replace('_', '\_', $name);
        $admin->exec("GRANT SELECT, INSERT, UPDATE, DELETE ON `$grantName`.* TO $account");
        $tenant = Database::open(array_replace($server, ['name' => $name, 'user' => $name, 'pass' => $password]));
        $tenant->query('SELECT id FROM branches LIMIT 1');
        $update = $registry->prepare("UPDATE organizations SET db_name = ?, db_secret = ?, status = 'ready' WHERE id = ? AND status = 'pending'");
        $update->execute([$name, Tenant::encrypt($password), $id]);
        echo $row['slug'] . " ready\n";
    } catch (Throwable $e) {
        $failed = true;
        fwrite(STDERR, $row['slug'] . ' ' . $e->getMessage() . "\n");
    } finally {
        $admin->exec('SET FOREIGN_KEY_CHECKS = 1');
        Database::useCliConnection(null);
    }
}
exit($failed ? 1 : 0);
