<?php
/**
 * سكربت التثبيت: ينشئ قاعدة البيانات وينفذ ملفات SQL وينشئ مستخدم المدير
 * الاستخدام: php install.php
 */
declare(strict_types=1);

define('BASE_PATH', __DIR__);
if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}
$config = require BASE_PATH . '/config/config.php';
if (isset($config['platform'])) {
    fwrite(STDERR, "Use scripts/provision_tenants.php in organization mode.\n");
    exit(1);
}
$cfg = $config['db'];
$adminPassword = getenv('RESTO_INITIAL_ADMIN_PASSWORD');
if (!preg_match('/^resto_[a-z0-9_]+$/D', $cfg['name'] ?? '') || empty($cfg['pass']) ||
    ($cfg['user'] ?? '') === 'root' || !is_string($adminPassword) || strlen($adminPassword) < 16) {
    fwrite(STDERR, "Use a dedicated Resto database and a unique initial admin password of 16+ characters.\n");
    exit(1);
}

echo "== تثبيت نظام Resto ==\n";

try {
    $pdo = new PDO(
        "mysql:host={$cfg['host']};port={$cfg['port']};charset={$cfg['charset']}",
        $cfg['user'], $cfg['pass'],
        [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
    );
} catch (PDOException $e) {
    die("فشل الاتصال بخادم MySQL: {$e->getMessage()}\n");
}

$pdo->exec("CREATE DATABASE IF NOT EXISTS `{$cfg['name']}` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci");
$pdo->exec("USE `{$cfg['name']}`");
echo "تم إنشاء قاعدة البيانات: {$cfg['name']}\n";

passthru(escapeshellarg(PHP_BINARY) . ' ' . escapeshellarg(BASE_PATH . '/scripts/migrate.php'), $status);
if ($status !== 0) {
    exit($status);
}

// إنشاء مستخدم المدير الافتراضي
$exists = (int)$pdo->query("SELECT COUNT(*) FROM users WHERE username = 'admin'")->fetchColumn();
if ($exists === 0) {
    $hash = password_hash($adminPassword, PASSWORD_DEFAULT);
    $stmt = $pdo->prepare(
        "INSERT INTO users (username, password_hash, full_name, role_id, branch_id)
         VALUES ('admin', ?, 'مدير النظام', 1, 1)"
    );
    $stmt->execute([$hash]);
    echo "تم إنشاء المستخدم: admin\n";
} else {
    echo "المستخدم admin موجود مسبقاً\n";
}

echo "== اكتمل التثبيت بنجاح ==\n";
echo "لتشغيل النظام: php -S 127.0.0.1:8186 -t public scripts/serve_local.php\n";
