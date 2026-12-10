<?php
// Router for the loopback PHP development server.
$public = dirname(__DIR__) . '/public';
$uri = rawurldecode(parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) ?: '/');
$asset = str_starts_with($uri, '/assets/');
if ($asset || in_array($uri, [
    '/service-worker.js', '/manifest.json', '/offline.html', '/privacy.html',
], true)) {
    $file = realpath($public . $uri);
    $root = $asset ? $public . '/assets/' : $public . '/';
    if ($file && str_starts_with($file, $root) && is_file($file)) {
        return false;
    }
}
require $public . '/index.php';
