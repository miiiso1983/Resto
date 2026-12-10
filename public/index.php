<?php
/**
 * نقطة الدخول الأمامية للنظام
 */
declare(strict_types=1);

define('BASE_PATH', dirname(__DIR__));

// Composer autoloader (PhpSpreadsheet + mPDF + App PSR-4)
if (file_exists(BASE_PATH . '/vendor/autoload.php')) {
    require BASE_PATH . '/vendor/autoload.php';
}

// محمّل الأصناف التلقائي (PSR-4 مبسّط: App\ => app/)
spl_autoload_register(function (string $class): void {
    if (str_starts_with($class, 'App\\')) {
        $file = BASE_PATH . '/app/' . str_replace('\\', '/', substr($class, 4)) . '.php';
        if (file_exists($file)) {
            require $file;
        }
    }
});

use App\Core\{App, Response, Tenant};
use App\Controllers\PlatformController;

App::configure();
$path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) ?: '/';
if (Tenant::enabled()) {
    header('Cache-Control: private, no-store');
    if ($path === '/owner' || str_starts_with($path, '/owner/')) {
        PlatformController::owner($path);
        exit;
    }
    if ($path === '/join') {
        PlatformController::join();
        exit;
    }
    if (preg_match('#^/brand/([a-z][a-z0-9-]{1,29})$#D', $path, $match)) {
        PlatformController::logo($match[1]);
        exit;
    }
}

App::boot();
if (str_starts_with($path, '/uploads/')) {
    \App\Core\Attachment::serve($path);
    exit;
}

$router = require BASE_PATH . '/config/routes.php';
$router->dispatch();
