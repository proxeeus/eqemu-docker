# eqemu-docker

Runs the complete [proxeeus/Server](https://github.com/proxeeus/Server) EQEmu server (with
Trilogy client support) in Docker: it compiles the server from your local clone of the source
and restores your database on first run, or a ready-made one with all the game content when you
have none. It also clones quests, plugins, lua_modules and maps from GitHub, then starts login,
world, ucs, queryserv and the zones for the run mode you pick. Every one of those repos is a
normal git clone on this Mac that you can edit, commit and push.

Built for Docker Desktop on Apple Silicon. Nothing in it is Mac-specific, so it should also work on
other Docker hosts (untested there).

## What you need

- **Docker Desktop** (Apple Silicon or another Docker host), with the memory and disk given in
  [First-time setup](#first-time-setup).
- **The EverQuest Trilogy client**, your own copy. This is the 2001 client (`eqgame.exe` built
  21 August 2001), and the server is made for it: its login, its protocol and its game mechanics.
  No game files come with this stack or any of its repos. Play it on Windows, or as a native Apple
  silicon app built from your copy with
  [everquest-trilogy-mac](https://github.com/proxeeus/everquest-trilogy-mac). The same client folder
  is what [VisualEQ](#visualeq) reads zones from.

## The stack

Every part is a public repo. This one clones the others where it needs them; you edit, commit and
push those clones with your usual git setup.

| Repo | What it is | Where it goes |
|---|---|---|
| [proxeeus/eqemu-docker](https://github.com/proxeeus/eqemu-docker) | This repo: Docker setup, `eqctl`, first-run helpers | here |
| [proxeeus/Server](https://github.com/proxeeus/Server) | The EQEmu server with Trilogy client support (C++) | `server/`, by `./eqctl build` |
| [proxeeus/eqemu_db](https://github.com/proxeeus/eqemu_db) | The [starter database](#the-starter-database): game content, no player data | downloaded by `db-init` when `import/` is empty |
| [proxeeus/quests](https://github.com/proxeeus/quests) | Quest scripts (Perl and Lua) | `content/quests/` |
| [proxeeus/plugins](https://github.com/proxeeus/plugins) | Perl quest plugins | `content/plugins/` |
| [proxeeus/lua_modules](https://github.com/proxeeus/lua_modules) | Lua quest modules | `content/lua_modules/` |
| [proxeeus/maps](https://github.com/proxeeus/maps) | Zone maps (base, nav, water, path) | `content/maps/` |
| [proxeeus/botroster](https://github.com/proxeeus/botroster) | Web: bot roster and vault | `web/botroster/` |
| [proxeeus/playtest](https://github.com/proxeeus/playtest) | Web: playtest control panel | `web/playtest/` |
| [proxeeus/charbrowser](https://github.com/proxeeus/charbrowser) | Web: character browser | `web/charbrowser/` |
| [proxeeus/EQEmuAllakhazamClone](https://github.com/proxeeus/EQEmuAllakhazamClone) | Web: items, spells, NPCs, zones | `web/EQEmuAllakhazamClone/` |
| [proxeeus/peqphpeditor](https://github.com/proxeeus/peqphpeditor) | Web: database editor | `web/peqphpeditor/` |
| [proxeeus/visualeq](https://github.com/proxeeus/visualeq) | 3D zone and spawn editor | `visualeq/`, by `./eqctl visualeq` |
| [proxeeus/everquest-trilogy-mac](https://github.com/proxeeus/everquest-trilogy-mac) | The Trilogy client as a native Apple silicon app, built from your own copy | wherever you like; not cloned by this stack |

Each `*_REPO` / `*_REF` pair in `.env` can point a clone at another fork or branch.

## What runs

| Service | What it does |
|---|---|
| `db` | MariaDB 10.11, data in the `eqemu_eq-db` volume |
| `db-init` | One-shot. Imports the newest dump from `import/`, or the [starter database](#the-starter-database) when there is none, into an **empty** database. Never overwrites anything |
| `content-init` | One-shot. Clones or safely fast-forwards `content/{quests,plugins,lua_modules,maps}` |
| `shared-memory` | One-shot. Loads items, spells and the rest into shared memory for the zones |
| `login` | Loginserver (Trilogy login on UDP 5996) |
| `world` | World server (UDP 9000) |
| `queryserv`, `ucs` | Same as on Windows |
| `zones` | The zone processes for `EQ_MODE` |
| `eq-net` | Holds the shared network stack and publishes the ports |
| `web-init` | One-shot. Clones or safely fast-forwards the web tools into `web/` and writes missing configs |
| `web` | Apache + PHP 8.4 serving the web tools on port 8080 |
| `wiki` | Offline copy of the Project 1999 wiki, at `/wiki/`. See [Project 1999 wiki](#project-1999-wiki) |
| `visualeq` | Optional, off by default. Browser version of VisualEQ; the normal one is a Mac app, see [VisualEQ](#visualeq) |

## Run modes

Set `EQ_MODE` in `.env`, or run `./eqctl mode <name>`. It restarts the zones, or starts the whole server if it is down.

| `EQ_MODE` | Same as | eqlaunch launchers | Dynamic zones | Static zones |
|---|---|---|---|---|
| `light` | LIGHT.bat | none | 6 | none |
| `trilogy` | TRILOGY.bat | none | 0 | ecommons, freportw, halas, thurgadina |
| `ships` | SHIPS.bat | Ships | 2 | none |
| `kunark` | KUNARK.bat | Ships, Kunark | 2 | none |
| `velious` | VELIOUS.bat | Ships, Velious | 3 | none |
| `velious-noships` | VELIOUS (no ships).bat | Velious | 3 | none |
| `full` | FULL.bat | Ships, zones, Kunark, Velious (119 zones) | 0 | none |

The launchers' zone lists and ports come from the `launcher` and `launcher_zones` tables, as on Windows.

## First-time setup

1. **Docker Desktop settings.** In Settings > Resources, give Docker at least 8 GB of memory
   (more for `full`) and 64 GB of disk.
2. **Clone this repo**
   ```sh
   git clone https://github.com/proxeeus/eqemu-docker.git ~/eqemu-docker
   cd ~/eqemu-docker
   ```
3. **Settings**
   ```sh
   cp .env.example .env
   open -e .env
   ```
   Change every value marked `CHANGE`. The important one is `EQ_PUBLIC_IP`, this Mac's LAN IP.
4. **Database dump (optional).** To start from your own database, copy its dump (`.sql`, `.sql.gz`
   or `.zip`) into `import/`. Without one, the first start downloads the
   [starter database](#the-starter-database): all the game content, no accounts or characters.
5. **Build.** This clones proxeeus/Server (with its submodules) into `server/`, then compiles
   it. The first build compiles the whole server, which takes a while:
   ```sh
   ./eqctl build
   ```
6. **Start**
   ```sh
   docker compose up -d
   docker compose logs -f db-init content-init world
   ```
   The first start imports the dump and clones about 1.1 GB of maps, so give it a few minutes.
   `docker compose ps` should then show `login`, `world`, `ucs`, `queryserv`, `zones` and `web`
   running. The same first start clones and configures the web tools: open
   `http://<EQ_PUBLIC_IP>:8080/` (see [Web tools](#web-tools)).
7. **Point your Trilogy client at `EQ_PUBLIC_IP`.** In the client folder, `eqhost.txt`:
   ```
   [Registration Servers]
   {
   "192.168.1.XX:9000"
   }
   [Login Servers]
   {
   "192.168.1.XX:5996"
   }
   ```
   with your `EQ_PUBLIC_IP` in place of `192.168.1.XX`. When macOS asks whether Docker may accept
   incoming connections, allow it.
8. **Patch the client's spell file.** The client knows a spell only from its own `spdat.eff`, and
   the August 2001 one lacks the spells of the late-2001 patches (the Chardok revamp's Regal Band of
   Bathezid, the Essence weapons, the druid and wizard Velious ports and a few more). The server
   expects them, so add them to your copy, with the stack running:
   ```bash
   ./eqctl patch-client
   ```
   It reads the client folder from `EQ_CLIENT_DIR` in `.env` (or give the folder or the `spdat.eff`
   file as an argument), checks that the file is the 2001 original, keeps it as `spdat.eff.original`
   next to it (and a copy in `backups/client/`), and writes the patched file in its place. Nothing
   is downloaded: the new records are built from your file and the database. If the client is on
   another computer, copy its `spdat.eff` here, run the command on that file, and copy
   `backups/client/spdat.eff.patched` back as `spdat.eff`. Without the patch the game works, but
   those spells show up blank. When the stack adds more spells, or changes a value of one the client
   already has (the Flowing Thought mana regen), run it again: it changes only what your file lacks.
   Details: [tools/spdat](tools/spdat/README.md).
9. **Log in.** With the starter database there are no accounts yet: log in with any new name and
   password to create yours. To make it a GM, run
   `UPDATE account SET status = 255 WHERE name = 'yourname';` in the database (port 3307, user
   `DB_USER`), then log in again.

## Everyday commands

```sh
docker compose up -d                # start (or apply .env changes)
docker compose down                 # stop everything; database and content are kept
docker compose logs -f world zones  # follow logs (files are also in ./logs)
./eqctl mode kunark                 # switch zone set
./eqctl build                       # recompile the server from ./server
./eqctl backup                      # dump the database to ./backups
./eqctl publish-db                  # update the starter database on GitHub (see below)
./eqctl shared-memory               # after editing items/spells in the DB
./eqctl patch-client                # add the server's extra spells to the client's spdat.eff
./eqctl status
```

## Editing quests, plugins, lua_modules, maps

They are normal git clones on this Mac, in `content/`. Edit them, then commit and push with your usual
git setup. Quest changes apply in game with `#reloadquest`; map changes need the zone restarted.

On each `docker compose up`, `content-init` updates a clone **only** when it has no uncommitted
changes, no untracked files and no unpushed commits, and GitHub is simply ahead
(fast-forward). In every other case it leaves the folder exactly as it is and says why in
`docker compose logs content-init`. Set `CONTENT_AUTO_PULL=false` to turn updates off entirely.

## Web tools

`docker compose up -d` also starts the web tools at **http://&lt;EQ_PUBLIC_IP&gt;:8080/** (a landing
page links to each one), at the same paths as under XAMPP:

| Path | Tool | Repo |
|---|---|---|
| `/playtest/` | Admin panel | proxeeus/playtest |
| `/botroster/` | Bot roster and vault | proxeeus/botroster |
| `/charbrowser/` | Character browser | proxeeus/charbrowser |
| `/EQEmuAllakhazamClone/` | Items, spells, NPCs, zones | proxeeus/EQEmuAllakhazamClone |
| `/peqphpeditor/` | Database editor | proxeeus/peqphpeditor |
| `/wiki/` | [Project 1999 wiki](#project-1999-wiki), offline | none (a downloaded file) |

They run on PHP 8.4 + Apache with the PHP settings of the XAMPP install. Nothing to install by
hand: on the first `docker compose up -d`, the `web` image is built, `web-init` clones all five tools
into `web/` and writes their configs, then `web` starts. Each tool is a normal git clone you can edit,
commit and push; on later starts `web-init` updates them under the same rules as `content/` (only
clean fast-forwards; `WEB_AUTO_PULL=false` turns updates off). PHP changes are live on the next page
load. If you delete a tool's folder, the next `up` clones and configures it again.

**Configs.** When a tool's config file is missing, `web-init` writes one with your XAMPP settings:
`botroster/api/config.php`, `playtest/api/config.php`, `charbrowser/include/config.php`,
`EQEmuAllakhazamClone/includes/config.php` and `peqphpeditor/config.php`. Existing configs are never
touched. Each repo gitignores its config. The generated ones read the database settings from `.env`,
so they contain no database password.

All five repos are public. To use a private fork instead, point its `*_REPO` setting at it and put a
GitHub token with read access in `GITHUB_TOKEN`; the token is never written into the clone.

Set `PLAYTEST_PASSWORD` in `.env` to log in to the panel. The `web` container shares the game
servers' network stack, so playtest reaches world's telnet console and the zones' APIs on
127.0.0.1, as on Windows.

### Project 1999 wiki

**http://&lt;EQ_PUBLIC_IP&gt;:8080/wiki/** is an offline copy of the [Project 1999 wiki](https://wiki.project1999.com/):
its articles and images, with search in the bar at the top. The first `docker compose up -d` downloads
it (5 GB) into `wiki/`; nothing else waits for it. Follow it with `docker compose logs -f wiki`. An
interrupted download continues where it stopped, and the finished file is checked against its checksum.

The wiki itself blocks automated downloads, so this is [a copy on the Internet Archive](https://archive.org/details/project1999wiki),
an unofficial one made on 30 November 2026 from the mirror p99.funcamp.net. It is a single file in the
format of [Kiwix](https://kiwix.org), whose server runs in the `wiki` container.

- It is a snapshot of that mirror, which was itself behind: the newest edits found in it are from
  9 September 2026, and many auction prices stop in March. It doesn't update itself,
  and has no editing, page history or `Special:` pages.
- To use another file (a newer copy, or the 0.8 GB lite edition), set `WIKI_ZIM_URL` and
  `WIKI_ZIM_SHA1` in `.env`, run `docker compose up -d wiki`, then delete the old file from `wiki/`.
- If you already have the file, put it in `wiki/` under its original name before the first start.
- Scripts inside the archived pages are blocked, because they would run on the same address as the
  PEQ editor and the playtest panel. So tables can't be re-sorted by clicking a column, and the wiki's
  own search box on the left does nothing: use the one at the top. Every server's auction prices are
  shown, instead of one at a time.
- The text and images belong to the wiki's authors: keep it on your own network.

### VisualEQ

VisualEQ is a 3D program, so it runs as a normal Mac app with the Mac's graphics chip rather than in
Docker. Set `EQ_CLIENT_DIR` in `.env` to your EverQuest client folder (the one with the `.s3d` files),
start the server, then:

```bash
./eqctl visualeq
```

This clones `visualeq/` if it isn't there, compiles it, connects it to this database and opens it. The
first run takes a few minutes. Afterwards you can also open it from the VisualEQ link on the web tools
page, or keep it in the Dock. It needs Apple's command line tools (`xcode-select --install`); .NET runs
in a container, so you don't have to install it.

In the app, pick a zone from the list. Zones and character models are read straight from your client's
files; nothing is converted or copied.

With a zone open, the lists are on the left (**NPCs**, **Routes**, **Zone lines**) and what you click, there or in the
zone, is on the right. To change things, turn on **Editing** at the top. Nothing is saved before you press **Save to
database** at the bottom; **Undo** and **Review** take changes back. Copies of an NPC or its loot, and new empty loot
tables, drops and faction sets, are the exception: their window says that they are written at once. **Help** (F1) has
all keys and mouse actions.

The **Routes** tab starts with the NPC routes that need fixing: NPCs that never move, that go through walls, or that
follow a messy recording. To fix one:

1. Pick it, or press **Next >**. The green line is the new route, the yellow one the old, and red goes through walls.
2. Press **Fix this**. **Undo this fix** takes it back.
3. Press **Save to database**. Then `#repop` the zone in game.

**Fix many...** does all the safe ones in one go and lists the ones to look at first. NPCs that never move have no
button; the panel says why they don't. Routes that a quest or event uses, and all boat routes, are locked and never
changed. **Details** shows the technical side.

Routes not in the list are fine or best left alone: some NPCs take a shortcut through something, but don't get stuck.
The lines show the way the server leads its NPCs, worked out from its own maps in `content/maps`.

A zone line shown in red as **doesn't work as a wall** also catches people who are nowhere near it, or only people on the
wrong side. Pick it and press the blue **Use ... instead** button: it puts a few small boxes in its place.

A box is as deep as it is wide. For a wide doorway, press **Duplicate** (Ctrl+D) to put more small ones next to it.

Saving first keeps the old waypoints, in `~/Library/Application Support/VisualEQ/undo/`
(`visualeq-data/VisualEQ/undo/` for the browser version). To put
the old waypoints back, run that file:

```bash
docker compose exec -T db sh -c 'exec mariadb -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' < "$HOME/Library/Application Support/VisualEQ/undo/<file>.sql"
```

Good to know:

- `visualeq/` is a normal git clone, updated under the same rules as the web tools. After editing it,
  quit VisualEQ and run `./eqctl visualeq` again: it recompiles only when the source changed. If it
  doesn't compile, you see the errors and the last working version opens.
- Cmd works like Ctrl in every shortcut. Movement keys go by position: W A S D is Z Q S D on AZERTY.
- The database connection and client folder are set from `.env` each time you start it with `./eqctl
  visualeq`. Settings and unsaved changes are in `~/Library/Application Support/VisualEQ`.
- Saving in VisualEQ changes the live database. Zones pick up spawn changes on `#repop`.
- On an M2 Pro at full Retina resolution, East Freeport runs at 120 frames per second and Greater
  Faydark at about 75, with all their spawns.

**In a browser (optional, slow).** For devices that can't run the app, `COMPOSE_PROFILES=visualeq-web` in
`.env` and `docker compose up -d` start a container that runs VisualEQ on a virtual screen and streams it
to **http://&lt;EQ_PUBLIC_IP&gt;:8080/visualeq/**. Docker on a Mac has no access to the graphics chip, so
it draws with the CPU: about 15-20 frames per second in dense zones. Everyone who opens the page controls
the same session. The `VISUALEQ_*` settings in `.env.example` are for this version. After editing
`visualeq/`, run `docker compose restart visualeq`.

The Windows version still works too. To point it at this database, set `DB_BIND=0.0.0.0` in `.env`, run
`docker compose up -d`, and in VisualEQ's Database Connection use host `EQ_PUBLIC_IP`,
port `DB_HOST_PORT` (3307), user `DB_USER` and password `DB_PASSWORD`.

## Editing and updating the server code

`server/` is a normal git clone of proxeeus/Server, submodules included. The image is compiled from
exactly what is in that folder, uncommitted edits included, so you can try a change before you
commit it:

```sh
cd server
git pull --recurse-submodules   # or switch branch, edit, commit, push: your usual git workflow
cd ..
./eqctl build                   # recompiles; ccache makes small changes quick
docker compose up -d            # restarts the services that use the new image
```

`/opt/eqemu/SERVER_COMMIT` in the image records the commit that was built, with `-dirty` when
`server/` had uncommitted changes. World applies pending database updates automatically when it
starts.

The Docker build uses GCC on Linux, which is stricter than MSVC in places. Code that builds on
Windows can still fail here; fix it in `server/` and commit, so both builds stay in step.

## Crashes

When a server process crashes, it writes a stack trace of every thread to `logs/crashes/`, with function
names, files and line numbers. GDB is in the image for this. Reading the zone's debug information takes a
few seconds; the process then exits and is started again as usual. Traces stay on this machine. They can
contain values such as the database password, so look before you share one.

## Ports

| Port | Use |
|---|---|
| UDP 5996 | Trilogy login |
| UDP 9000 | World |
| UDP 1200-1332 | Static zone ports (`launcher_zones`) |
| UDP 7000-7049 | Dynamic zones (`ZONE_PORT_LOW` / `ZONE_PORT_HIGH`) |
| TCP 127.0.0.1:9001 | World telnet console (this Mac only) |
| TCP 127.0.0.1:3307 | MariaDB (this Mac only; `DB_BIND=0.0.0.0` opens it to your LAN) |
| TCP 8080 | Web tools (`WEB_PORT`; `WEB_BIND=127.0.0.1` limits it to this Mac) |

All game ports are published 1:1, because the client is told to connect to `EQ_PUBLIC_IP` on the
port the server picked.

## The starter database

[proxeeus/eqemu_db](https://github.com/proxeeus/eqemu_db) holds `master.zip`, a copy of this
database that anyone can use: every table, view and function, with the game content and no player
data. `db-init` downloads it when `import/` is empty (`DB_SHARE_REPO` / `DB_SHARE_REF` in `.env`;
empty `DB_SHARE_REPO` turns that off).

To update it with your current database:

```sh
./eqctl publish-db --dry-run   # build and check it only
./eqctl publish-db             # build, check, show the changes, ask, then commit and push
```

[`tools/db_share/tables.conf`](tools/db_share/tables.conf) decides which tables keep their rows. Tables
marked `strip` (accounts, logins, characters, the player's bots, guilds, logs, runtime state) are
created empty. When a table matches no rule, nothing is published until you add one, so a new
table can't leak by accident. Before pushing, the dump is imported into a scratch database and
checked: every table is there, the stripped ones are empty, and none of your IP addresses,
e-mails, password hashes or `.env` passwords appear in it. The dump stays in `backups/shareable/`,
and the eqemu_db clone it commits to is `./eqemu_db`. The repo's `TABLES.md` lists every table with
its row count, so its diff shows what changed between two versions.

## Starting over

`docker compose down -v` deletes the database volume. Only do this when you mean to re-import from
`import/` (or the starter database) on the next `up`; take a backup first with `./eqctl backup`.
