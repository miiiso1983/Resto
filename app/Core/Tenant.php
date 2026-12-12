<?php
namespace App\Core;

use PDO;

final class Tenant
{
    private static ?PDO $registry = null;
    private static ?array $organization = null;

    public static function enabled(): bool
    {
        return App::config('platform') !== null;
    }

    public static function registry(): PDO
    {
        return self::$registry ??= Database::open(App::config('platform')['db']);
    }

    public static function find(string $slug, bool $withLogo = false): ?array
    {
        if (!preg_match('/^[a-z][a-z0-9-]{1,29}$/D', $slug)) {
            return null;
        }
        $columns = $withLogo ? 'status, logo_mime, logo' :
            'slug, name, status, auth_version, db_name, db_secret, primary_color, accent_color, logo_mime';
        $stmt = self::registry()->prepare("SELECT $columns FROM organizations WHERE slug = ?");
        $stmt->execute([$slug]);
        return $stmt->fetch() ?: null;
    }

    public static function select(string $slug): bool
    {
        $organization = self::find($slug);
        if (!$organization || $organization['status'] !== 'active') {
            return false;
        }
        self::$organization = $organization;
        return true;
    }

    public static function scope(): ?string
    {
        return self::$organization
            ? self::$organization['slug'] . ':' . self::$organization['auth_version']
            : null;
    }

    public static function slug(): ?string
    {
        return self::$organization['slug'] ?? null;
    }

    public static function shared(): bool
    {
        return !empty(App::config('platform')['shared_schema']);
    }

    public static function tablePrefix(): ?string
    {
        return self::shared() && self::$organization ? self::$organization['db_name'] . '_' : null;
    }

    public static function database(): array
    {
        if (!self::$organization) {
            throw new \LogicException('Organization context required');
        }
        if (self::shared()) {
            return App::config('platform')['db'];
        }
        $name = self::$organization['db_name'];
        return array_replace(App::config('platform')['tenant_server'], [
            'name' => $name,
            'user' => $name,
            'pass' => self::decrypt(self::$organization['db_secret']),
        ]);
    }

    public static function encrypt(string $secret): string
    {
        $nonce = random_bytes(SODIUM_CRYPTO_SECRETBOX_NONCEBYTES);
        return base64_encode($nonce . sodium_crypto_secretbox($secret, $nonce, self::key()));
    }

    private static function decrypt(string $value): string
    {
        $bytes = base64_decode($value, true);
        $size = SODIUM_CRYPTO_SECRETBOX_NONCEBYTES;
        $value = sodium_crypto_secretbox_open(substr($bytes, $size), substr($bytes, 0, $size), self::key());
        if ($value === false) {
            throw new \RuntimeException('Invalid organization database credentials');
        }
        return $value;
    }

    private static function key(): string
    {
        return sodium_hex2bin(App::config('platform')['credential_key']);
    }

    public static function brand(): array
    {
        $org = self::$organization;
        return [
            'slug' => $org['slug'] ?? null,
            'name' => $org['name'] ?? null,
            'primary' => $org['primary_color'] ?? '#49233f',
            'accent' => $org['accent_color'] ?? '#d89b73',
            'logo' => !empty($org['logo_mime']) ? '/brand/' . $org['slug'] : null,
        ];
    }

    public static function loginIdentity(string $username, ?string $requestedOrganization = null): array
    {
        $username = trim($username);
        if (!self::enabled() || $requestedOrganization !== null) {
            return [$username, $requestedOrganization];
        }
        if (preg_match('/^(.+)@([a-z][a-z0-9-]{1,29})$/D', $username, $parts)) {
            return [$parts[1], $parts[2]];
        }
        return [$username, null];
    }

    public static function resolve(string $path): void
    {
        $api = str_starts_with($path, '/api/');
        $header = $_SERVER['HTTP_AUTHORIZATION'] ?? '';
        $token = null;
        if (preg_match('/^Bearer (\S+)$/iD', $header, $matches)) {
            $token = $matches[1];
        } elseif ($path === '/mobile/web-auth') {
            $form = $_POST;
            if (!$form && $_SERVER['REQUEST_METHOD'] === 'POST') {
                parse_str(file_get_contents('php://input'), $form);
                $_POST = $form;
            }
            $token = $form['token'] ?? $_GET['token'] ?? null;
        } elseif ($path === '/hr/clock') {
            $token = $_GET['mobile_token'] ?? null;
        }

        $requested = $_GET['org'] ?? null;
        $operation = $_SERVER['REQUEST_METHOD'] === 'POST';
        if ($operation && $path === '/login') {
            $requested = $_POST['org'] ?? $requested;
            if ($requested === null) {
                [, $requested] = self::loginIdentity((string)($_POST['username'] ?? ''));
            }
        }
        if ($operation && $path === '/api/login') {
            $body = json_decode(file_get_contents('php://input'), true);
            $requested = $body['org'] ?? $_POST['org'] ?? $requested;
            if ($requested === null) {
                [, $requested] = self::loginIdentity((string)($body['username'] ?? $_POST['username'] ?? ''));
            }
            $token = null;
        }

        $sessionScope = $_SESSION['tenant_scope'] ?? null;
        $claims = is_string($token) ? ApiAuth::claims($token) : null;
        $scope = $token !== null ? ($claims['org'] ?? null) : ($api ? null : $sessionScope);
        $slug = is_string($scope) ? explode(':', $scope, 2)[0] : null;
        if (($token !== null && $scope === null)
            || ($token !== null && !$api && $sessionScope && $sessionScope !== $scope)
            || ($requested !== null && (!is_string($requested) || ($slug !== null && $requested !== $slug)))) {
            self::deny($api);
        }
        $slug ??= $requested;
        if (is_string($slug) && self::select($slug) && ($scope === null || self::scope() === $scope)) {
            return;
        }
        if ($scope !== null) {
            if (!$api && $token === null) {
                Auth::logout();
                Response::redirect('/login');
            }
            self::deny($api);
        }
        if ($path === '/login' || (!$operation && in_array($path, ['/', '/privacy.html'], true))) {
            return;
        }
        if ($slug === null && !$api && !str_starts_with($path, '/uploads/') && !str_starts_with($path, '/book')) {
            Response::redirect('/login');
        }
        self::deny($api);
    }

    private static function deny(bool $api): never
    {
        if ($api) {
            Response::json(['error' => 'organization unavailable or unauthorized'], 401);
            exit;
        }
        Response::abort(403, 'المؤسسة غير متاحة أو الحساب غير مخوّل');
    }
}
