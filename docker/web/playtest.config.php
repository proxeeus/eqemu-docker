<?php
// Written by eqemu-docker (web-init) because api/config.php was missing. Gitignored by
// playtest; edit freely, web-init never overwrites it.

// The panel password: PLAYTEST_PASSWORD in .env. Empty, or still the CHANGE-ME placeholder
// from .env.example, means no password: the panel then refuses every login.
$playtest_password = (string)getenv('PLAYTEST_PASSWORD');
if (strpos($playtest_password, 'CHANGE-ME') === 0) {
    $playtest_password = '';
}

return [
    'password'       => $playtest_password,

    // Random string used to sign the login cookie. Changing it logs every device out.
    'session_secret' => '__SESSION_SECRET__',
    'session_days'   => 30,

    // Rendered by the web container from .env at every start (same values as the server's).
    'eqemu_config'   => '/etc/eqemu/eqemu_config.json',

    // The web container shares the game servers' network stack, so world's telnet console
    // and every zone's websocket API are on 127.0.0.1, which they trust as admin.
    'console_host'   => '127.0.0.1',
    'console_port'   => null,

    // 0 classic, 1 Kunark, 2 Velious: what the Trilogy client has.
    'max_expansion'  => 2,
];
