<?php
// Copy to config/provision.local.php for the CLI worker on the isolated Resto MySQL instance.
return [
    'socket' => __DIR__ . '/../.local/mysql.sock',
    'user' => 'root',
    'pass' => '',
    'account_host' => 'localhost',
];
