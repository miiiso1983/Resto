<?php
/**
 * إعدادات النظام العامة
 */
return [
    'app_name'  => 'Resto',
    'base_url'  => '',              // يُترك فارغاً عند استخدام خادم PHP المدمج
    'timezone'  => 'Asia/Baghdad',
    'locale'    => 'ar',
    'db' => [
        'host'     => '127.0.0.1',
        'port'     => 3306,
        'name'     => 'resto_example',
        'user'     => 'resto_example_user',
        'pass'     => '',
        'charset'  => 'utf8mb4',
    ],
    'session_name' => 'RESTO_EXAMPLE_SESS',
    'currency'     => 'IQD',
    // Uncomment after setting up the dedicated Resto registry and local provisioning worker.
    /*
    'platform' => [
        'db' => [
            'host' => '127.0.0.1', 'port' => 33367, 'charset' => 'utf8mb4',
            'name' => 'resto_registry', 'user' => 'resto_registry', 'pass' => '',
        ],
        'tenant_server' => ['host' => '127.0.0.1', 'port' => 33367, 'charset' => 'utf8mb4'],
        'credential_key' => '', // bin2hex(random_bytes(32))
        'owner' => [
            'username' => 'resto_owner',
            'password_hash' => '', // password_hash($password, PASSWORD_DEFAULT)
        ],
    ],
    */
    // مفتاح توقيع رموز API الخاصة بتطبيق الموبايل
    'api_secret'   => 'CHANGE_ME_TO_RANDOM_64_CHARS',
    // إعدادات المزامنة الهجينة مع الخادم المركزي (اختياري)
    'sync' => [
        'enabled'    => false,                  // فعّل بعد ضبط رابط الخادم المركزي
        'remote_url' => '',                     // مثال: https://cloud.example.com
        'remote_key' => 'CHANGE_ME_SYNC_KEY',    // مفتاح مصادقة يُرسل مع كل طلب مزامنة
        'timeout'    => 15,                      // مهلة الاتصال بالثواني
    ],
];
