<?php
namespace App\Core;

final class Attachment
{
    public static function directory(string $subdir = ''): string
    {
        $slug = Tenant::slug();
        if (Tenant::enabled() && $slug === null) {
            throw new \LogicException('Organization required for attachments');
        }
        $root = BASE_PATH . '/storage/resto/' . ($slug ?? 'standalone');
        return $subdir === '' ? $root : $root . '/' . $subdir;
    }

    public static function url(string $file): string
    {
        return '/uploads/' . (Tenant::slug() ? Tenant::slug() . '/' : '') . $file;
    }

    public static function localPath(string $url): ?string
    {
        $prefix = self::url('');
        if (!str_starts_with($url, $prefix)) {
            return null;
        }
        $relative = substr($url, strlen($prefix));
        if (!preg_match('#^[a-zA-Z0-9_-][a-zA-Z0-9_.-]*(?:/[a-zA-Z0-9_-][a-zA-Z0-9_.-]*)*$#D', $relative)) {
            return null;
        }
        $root = realpath(self::directory());
        $file = realpath(self::directory($relative));
        return $root && $file && str_starts_with($file, $root . DIRECTORY_SEPARATOR) && is_file($file) ? $file : null;
    }

    public static function serve(string $path): never
    {
        if (!Auth::check() && !ApiAuth::check()) {
            Response::abort(403, 'يلزم تسجيل الدخول');
        }
        $file = self::localPath($path);
        if (!$file) {
            Response::abort(404, 'الملف غير موجود');
        }
        $mime = mime_content_type($file) ?: 'application/octet-stream';
        $inline = in_array($mime, ['image/png', 'image/jpeg', 'image/webp', 'image/gif', 'application/pdf',
            'video/webm', 'audio/webm', 'audio/ogg', 'audio/mp4', 'audio/mpeg', 'audio/x-wav', 'audio/aac'], true);
        header('Cache-Control: private, no-store');
        header('X-Content-Type-Options: nosniff');
        header("Content-Security-Policy: sandbox; default-src 'none'");
        header('Content-Type: ' . ($inline ? $mime : 'application/octet-stream'));
        header('Content-Disposition: ' . ($inline ? 'inline' : 'attachment') . '; filename="' . basename($file) . '"');
        header('Content-Length: ' . filesize($file));
        readfile($file);
        exit;
    }
}
