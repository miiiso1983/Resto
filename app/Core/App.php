<?php
namespace App\Core;

/**
 * نواة التطبيق: الإعدادات + التمهيد
 */
class App
{
    private static array $config = [];

    public static function configure(): void
    {
        if (self::$config) {
            return;
        }
        self::$config = require BASE_PATH . '/config/config.php';
        date_default_timezone_set(self::$config['timezone']);
    }

    public static function boot(): void
    {
        self::configure();
        if (session_status() !== PHP_SESSION_ACTIVE) {
            session_name(self::$config['session_name']);
            session_start([
                'use_strict_mode' => 1,
                'cookie_httponly' => true,
                'cookie_samesite' => 'Lax',
                'cookie_secure' => !empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off',
            ]);
        }
        // إعادة تحميل بيانات المستخدم/الدور/الصلاحيات من قاعدة البيانات في كل طلب
        // لتنعكس تغييرات الصلاحيات مباشرة دون إعادة تسجيل الدخول.
        if (Tenant::enabled() && PHP_SAPI !== 'cli') {
            header('Cache-Control: private, no-store');
            $path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) ?: '/';
            if (str_starts_with($path, '/api/') || isset($_SERVER['HTTP_AUTHORIZATION'])) {
                session_write_close();
                $_SESSION = [];
            } elseif (isset($_SESSION['user_id']) && empty($_SESSION['tenant_scope'])) {
                $_SESSION = [];
            }
            Tenant::resolve($path);
        }
        Auth::refresh();
        if (Tenant::enabled() && PHP_SAPI !== 'cli') {
            $expected = $_SERVER['HTTP_X_RESTO_SESSION_SCOPE'] ?? $_POST['_resto_scope'] ?? null;
            if ($expected !== null && $expected !== Tenant::scope() . ':' . Auth::id()) {
                Response::abort(403, 'تغيّرت جلسة المؤسسة، أعد تحميل الصفحة');
            }
        }
        HrWorkflowService::register();

        // ربط الموافقات الديناميكية بالحجوزات
        WorkflowEngine::registerOutcomeHandler('reservation_approval', function (array $request, string $status, int $actorId, string $notes) {
            ReservationService::applyWorkflowOutcome($request, $status, $actorId, $notes);
        });

        // ربط الموافقات الديناميكية بطلبات المواد والمشتريات
        WorkflowEngine::registerOutcomeHandler('material_request', function (array $request, string $status, int $actorId, string $notes) {
            MaterialRequestService::handleWorkflowOutcome($request, $status, $actorId, $notes);
        });
        WorkflowEngine::registerOutcomeHandler('purchase_request', function (array $request, string $status, int $actorId, string $notes) {
            $entityId = (int)($request['data']['entity_id'] ?? 0);
            if (!$entityId) return;
            if ($status === 'approved') {
                Database::query("UPDATE purchase_requests SET status = 'approved' WHERE id = ?", [$entityId]);
            } elseif ($status === 'rejected') {
                Database::query("UPDATE purchase_requests SET status = 'rejected' WHERE id = ?", [$entityId]);
            }
        });
    }

    public static function config(string $key, $default = null)
    {
        return self::$config[$key] ?? $default;
    }
}
