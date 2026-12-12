<?php
namespace App\Controllers;

use App\Core\{App, Database, Response, Tenant};
use PDOException;

final class PlatformController
{
    private static function startOwnerSession(): void
    {
        session_name('RESTO_PLATFORM_OWNER');
        session_start([
            'use_strict_mode' => 1,
            'cookie_path' => '/owner',
            'cookie_httponly' => true,
            'cookie_samesite' => 'Strict',
            'cookie_secure' => !empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off',
        ]);
    }

    public static function loginAsOwner(string $username, string $password): bool
    {
        $owner = App::config('platform')['owner'];
        if (!hash_equals($owner['username'], $username) || !password_verify($password, $owner['password_hash'])) {
            return false;
        }
        $_SESSION = [];
        session_write_close();
        self::startOwnerSession();
        session_regenerate_id(true);
        $_SESSION = ['owner' => true, 'csrf' => bin2hex(random_bytes(32))];
        return true;
    }

    public static function owner(string $path): void
    {
        self::startOwnerSession();
        $_SESSION['csrf'] ??= bin2hex(random_bytes(32));
        $post = $_SERVER['REQUEST_METHOD'] === 'POST';
        $error = '';
        if ($post) {
            if (!hash_equals($_SESSION['csrf'], (string)($_POST['csrf'] ?? ''))) {
                Response::abort(403, 'الطلب غير صالح');
            }
            if (empty($_SESSION['owner'])) {
                Response::abort(403, 'يلزم تسجيل دخول المالك');
            } elseif ($path === '/owner/logout') {
                $_SESSION = [];
                session_destroy();
                Response::redirect('/login');
            } else {
                try {
                    self::ownerAction($path);
                    Response::redirect('/owner');
                } catch (\InvalidArgumentException $e) {
                    $error = $e->getMessage();
                    http_response_code(422);
                } catch (PDOException $e) {
                    if ((int)($e->errorInfo[1] ?? 0) !== 1062) {
                        throw $e;
                    }
                    $error = 'رمز المؤسسة مستخدم بالفعل';
                    http_response_code(409);
                }
            }
        } elseif (!in_array($path, ['/owner', '/owner/login'], true)) {
            Response::abort(404, 'الصفحة غير موجودة');
        }

        if (!$post && empty($_SESSION['owner'])) {
            Response::redirect('/login');
        }
        $organizations = Tenant::registry()
            ->query('SELECT id, slug, name, kind, status, primary_color, accent_color, logo_mime FROM organizations ORDER BY id')
            ->fetchAll();
        $invite = $_SESSION['invite_link'] ?? null;
        unset($_SESSION['invite_link']);
        require BASE_PATH . '/app/Views/platform/owner.php';
    }

    private static function ownerAction(string $path): void
    {
        $db = Tenant::registry();
        if ($path === '/owner/create') {
            $slug = trim((string)($_POST['slug'] ?? ''));
            $name = trim((string)($_POST['name'] ?? ''));
            $kind = $_POST['kind'] ?? '';
            if (!preg_match('/^[a-z][a-z0-9-]{1,29}$/D', $slug) || $name === '' || mb_strlen($name) > 120
                || !in_array($kind, ['restaurant', 'chain'], true)) {
                throw new \InvalidArgumentException('أدخل اسم المؤسسة ورمزاً صالحاً ونوعها');
            }
            $db->prepare('INSERT INTO organizations (slug, name, kind) VALUES (?, ?, ?)')->execute([$slug, $name, $kind]);
            return;
        }

        $id = (int)($_POST['id'] ?? 0);
        if ($path === '/owner/status') {
            $status = $_POST['status'] ?? '';
            $from = match ($status) {
                'active' => "('ready','suspended')",
                'suspended' => "('active')",
                default => throw new \InvalidArgumentException('حالة المؤسسة غير صالحة'),
            };
            $stmt = $db->prepare("UPDATE organizations SET status = ?, auth_version = auth_version + 1 WHERE id = ? AND status IN $from");
            $stmt->execute([$status, $id]);
            if (!$stmt->rowCount()) {
                throw new \InvalidArgumentException('تعذر تغيير الحالة الحالية للمؤسسة');
            }
            return;
        }

        if ($path === '/owner/invite') {
            $username = trim((string)($_POST['username'] ?? ''));
            if (!preg_match('/^[a-zA-Z0-9_.@+-]{3,50}$/D', $username)) {
                throw new \InvalidArgumentException('أدخل اسم مستخدم صالحاً للمدير');
            }
            $token = bin2hex(random_bytes(32));
            $stmt = $db->prepare("INSERT INTO manager_invites (digest, organization_id, username, expires_at)
                SELECT ?, id, ?, NOW() + INTERVAL 48 HOUR FROM organizations WHERE id = ? AND status = 'active'");
            $stmt->execute([hash('sha256', $token), $username, $id]);
            if (!$stmt->rowCount()) {
                throw new \InvalidArgumentException('فعّل المؤسسة قبل دعوة مديرها');
            }
            $_SESSION['invite_link'] = '/join?token=' . $token;
            return;
        }

        if ($path === '/owner/brand') {
            $name = trim((string)($_POST['name'] ?? ''));
            $primary = (string)($_POST['primary'] ?? '');
            $accent = (string)($_POST['accent'] ?? '');
            if ($name === '' || mb_strlen($name) > 120 || !preg_match('/^#[0-9a-f]{6}$/iD', $primary)
                || !preg_match('/^#[0-9a-f]{6}$/iD', $accent)) {
                throw new \InvalidArgumentException('أدخل اسماً وألواناً صالحة');
            }

            $logo = $_FILES['logo'] ?? null;
            if ($logo && $logo['error'] !== UPLOAD_ERR_NO_FILE) {
                if ($logo['error'] !== UPLOAD_ERR_OK || $logo['size'] > 1048576 || !is_uploaded_file($logo['tmp_name'])) {
                    throw new \InvalidArgumentException('حجم الشعار الأقصى 1 ميغابايت');
                }
                $info = @getimagesize($logo['tmp_name']);
                if (!$info || !in_array($info['mime'], ['image/png', 'image/jpeg', 'image/webp'], true)
                    || max($info[0], $info[1]) > 2048) {
                    throw new \InvalidArgumentException('اختر شعار PNG أو JPEG أو WebP حتى 2048 بكسل');
                }
                $image = @imagecreatefromstring(file_get_contents($logo['tmp_name']));
                if (!$image) {
                    throw new \InvalidArgumentException('ملف الشعار تالف');
                }
                ob_start();
                imagealphablending($image, false);
                imagesavealpha($image, true);
                imagepng($image);
                $bytes = ob_get_clean();
                $db->prepare("UPDATE organizations SET name = ?, primary_color = ?, accent_color = ?, logo_mime = 'image/png', logo = ? WHERE id = ?")
                    ->execute([$name, $primary, $accent, $bytes, $id]);
            } else {
                $db->prepare('UPDATE organizations SET name = ?, primary_color = ?, accent_color = ? WHERE id = ?')
                    ->execute([$name, $primary, $accent, $id]);
            }
            return;
        }
        Response::abort(404, 'الصفحة غير موجودة');
    }

    public static function join(): void
    {
        header('Referrer-Policy: no-referrer');
        $post = $_SERVER['REQUEST_METHOD'] === 'POST';
        $token = (string)($post ? ($_POST['token'] ?? '') : ($_GET['token'] ?? ''));
        if (!preg_match('/^[0-9a-f]{64}$/D', $token)) {
            Response::abort(404, 'الدعوة غير متاحة');
        }
        $db = Tenant::registry();
        if ($post) {
            $db->beginTransaction();
        }
        $stmt = $db->prepare("SELECT i.username, o.slug, o.name FROM manager_invites i
            JOIN organizations o ON o.id = i.organization_id
            WHERE i.digest = ? AND i.expires_at > NOW() AND i.redeemed_at IS NULL AND o.status = 'active'"
            . ($post ? ' FOR UPDATE' : ''));
        $digest = hash('sha256', $token);
        $stmt->execute([$digest]);
        $invite = $stmt->fetch();
        if (!$invite) {
            Response::abort(404, 'الدعوة غير متاحة');
        }
        $error = '';
        if ($post) {
            $password = (string)($_POST['password'] ?? '');
            $name = trim((string)($_POST['name'] ?? ''));
            if (strlen($password) < 16 || strlen($password) > 72 || $name === '' || mb_strlen($name) > 120) {
                $error = 'أدخل اسمك وكلمة مرور من 16 إلى 72 بايت';
                $db->rollBack();
            } else {
                if (!Tenant::select($invite['slug'])) {
                    Response::abort(403, 'المؤسسة غير متاحة');
                }
                Database::beginTransaction();
                try {
                    $alreadyCreated = Database::query('SELECT 1 FROM manager_invite_redemptions WHERE digest = ?', [$digest])->fetchColumn();
                    if (!$alreadyCreated) {
                        Database::query("INSERT INTO users (username, password_hash, full_name, role_id, branch_id)
                            VALUES (?, ?, ?, (SELECT id FROM roles WHERE name = 'مدير النظام'), (SELECT MIN(id) FROM branches))",
                            [$invite['username'], password_hash($password, PASSWORD_DEFAULT), $name]);
                        Database::query('INSERT INTO manager_invite_redemptions (digest) VALUES (?)', [$digest]);
                    }
                    Database::commit();
                } catch (PDOException $e) {
                    Database::rollBack();
                    $db->rollBack();
                    if ((int)($e->errorInfo[1] ?? 0) !== 1062) {
                        throw $e;
                    }
                    Response::abort(409, 'اسم المستخدم مستخدم في هذه المؤسسة');
                }
                $db->prepare('UPDATE manager_invites SET redeemed_at = NOW() WHERE digest = ?')->execute([$digest]);
                $db->commit();
                Response::redirect('/login');
            }
        }
        require BASE_PATH . '/app/Views/platform/join.php';
    }

    public static function logo(string $slug): void
    {
        $org = Tenant::find($slug, withLogo: true);
        if (!$org || $org['status'] !== 'active' || !$org['logo_mime']) {
            Response::abort(404, 'الشعار غير موجود');
        }
        header('X-Content-Type-Options: nosniff');
        header('Content-Type: ' . $org['logo_mime']);
        echo $org['logo'];
    }
}
