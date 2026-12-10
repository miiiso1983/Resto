<?php
namespace App\Controllers;

use App\Core\{Controller, Auth, Response, ApiAuth};

/**
 * بوابة تطبيق الموبايل (صفحات PWA محسّنة للهاتف)
 */
class MobileController extends Controller
{
    public function index(): void
    {
        if (!Auth::id()) {
            Response::redirect('/login?redirect=/mobile');
            return;
        }
        $this->view('mobile/index', [
            'title' => 'Resto Mobile',
            'api_token' => ApiAuth::issueToken((int)Auth::id()),
        ]);
    }
}
