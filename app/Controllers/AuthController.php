<?php
namespace App\Controllers;

use App\Core\{Controller, Auth, Response, ApiAuth, Tenant};

class AuthController extends Controller
{
    public function loginForm(): void
    {
        if (Auth::check()) {
            Response::redirect('/dashboard');
        }
        $_SESSION['login_csrf'] ??= bin2hex(random_bytes(32));
        $this->viewBare('auth/login', ['error' => null]);
    }

    public function login(): void
    {
        $organization = $this->input('org');
        $rawUsername = trim((string)$this->input('username'));
        [$username] = Tenant::loginIdentity($rawUsername, is_string($organization) ? $organization : null);
        $password = (string)$this->input('password');

        if (Tenant::enabled() && Tenant::slug() === null && $organization === null
            && isset($_SESSION['login_csrf'])
            && hash_equals($_SESSION['login_csrf'], (string)$this->input('login_csrf', ''))
            && PlatformController::loginAsOwner($rawUsername, $password)) {
            Response::redirect('/owner');
        }
        if ((!Tenant::enabled() || Tenant::slug() !== null) && Auth::attempt($username, $password)) {
            Response::redirect(self::landingPage());
        }
        $_SESSION['login_csrf'] ??= bin2hex(random_bytes(32));
        $this->viewBare('auth/login', ['error' => 'اسم المستخدم أو كلمة المرور غير صحيحة']);
    }

    private static function landingPage(): string
    {
        return match (Auth::role()) {
            'كاشير' => Auth::can('pos.use') ? '/pos' : '/dashboard',
            'شيف' => Auth::can('kitchen.view') ? '/kitchen' : '/dashboard',
            'كابتن' => Auth::can('sales.view') ? '/captain' : '/dashboard',
            default => '/dashboard',
        };
    }

    public function logout(): void
    {
        Auth::logout();
        Response::redirect('/login');
    }

    /** تسجيل دخول WebView من الموبايل باستخدام API token */
    public function webAuth(): void
    {
        if (!$_POST && $_SERVER['REQUEST_METHOD'] === 'POST') {
            parse_str(file_get_contents('php://input'), $_POST);
        }
        $token = (string)$this->input('token');
        $redirect = (string)$this->input('redirect', '/dashboard');
        header('Referrer-Policy: no-referrer');
        if (!$token || str_starts_with($redirect, '//') || !preg_match('/^\/[-a-zA-Z0-9_.\/]*$/', $redirect)) {
            Response::redirect('/login');
            return;
        }
        $user = ApiAuth::validateToken($token);
        if (!$user) {
            Response::redirect('/login');
            return;
        }
        Auth::startSession((int)$user['id']);
        Auth::refresh();
        Response::redirect($redirect);
    }
}
