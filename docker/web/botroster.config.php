<?php
// Written by eqemu-docker (web-init) because api/config.php was missing. Gitignored by
// botroster; edit freely, web-init never overwrites it. The database settings come from the
// web container's environment (.env), so changing them there needs no edit here.
return [
    'db' => [
        'host'     => getenv('DB_HOST') ?: 'db',
        'port'     => 3306,
        'user'     => getenv('DB_USER'),
        'password' => getenv('DB_PASSWORD'),
        'name'     => getenv('DB_NAME'),
        'charset'  => 'utf8mb4',
    ],
    // Matches login.json security.mode = 14 (scrypt); the web image has the sodium extension.
    'encryption_mode'    => 14,
    'source_loginserver' => null,
    'session_secret'     => '__SESSION_SECRET__',
    'session_lifetime'   => 60 * 60 * 24 * 30,
];
