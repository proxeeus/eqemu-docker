# eqemu-docker

Runs the complete [proxeeus/Server](https://github.com/proxeeus/Server) EQEmu server (with
Trilogy client support) in Docker: it compiles the server from source and restores your database
on first run. It also clones quests, plugins, lua_modules and maps from GitHub, then starts
login, world, ucs, queryserv and the zones for the run mode you pick.

Built for Docker Desktop on Apple Silicon. Nothing in it is Mac-specific, so it should also work on
other Docker hosts (untested there).

## What runs

| Service | What it does |
|---|---|
| `db` | MariaDB 10.11, data in the `eqemu_eq-db` volume |
| `db-init` | One-shot. Imports the newest dump from `import/` into an **empty** database. Never overwrites anything |
| `content-init` | One-shot. Clones or safely fast-forwards `content/{quests,plugins,lua_modules,maps}` |
| `shared-memory` | One-shot. Loads items, spells and the rest into shared memory for the zones |
| `login` | Loginserver (Trilogy login on UDP 5996) |
| `world` | World server (UDP 9000) |
| `queryserv`, `ucs` | Same as on Windows |
| `zones` | The zone processes for `EQ_MODE` |
| `eq-net` | Holds the shared network stack and publishes the ports |

## Run modes

Set `EQ_MODE` in `.env`, or run `./eqctl mode <name>` while the server is up.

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
4. **Database dump.** Copy your dump (`.sql`, `.sql.gz` or `.zip`) into `import/`.
5. **Build** (the first build compiles the whole server, which takes a while):
   ```sh
   docker compose build
   ```
6. **Start**
   ```sh
   docker compose up -d
   docker compose logs -f db-init content-init world
   ```
   The first start imports the dump and clones about 1.1 GB of maps, so give it a few minutes.
   `docker compose ps` should then show `login`, `world`, `ucs`, `queryserv` and `zones` running.
7. **Point the EQ client at `EQ_PUBLIC_IP`.** When macOS asks whether Docker may accept
   incoming connections, allow it.

## Everyday commands

```sh
docker compose up -d                # start (or apply .env changes)
docker compose down                 # stop everything; database and content are kept
docker compose logs -f world zones  # follow logs (files are also in ./logs)
./eqctl mode kunark                 # switch zone set
./eqctl backup                      # dump the database to ./backups
./eqctl shared-memory               # after editing items/spells in the DB
./eqctl status
```

## Editing quests, plugins, lua_modules, maps

They are normal git clones on this Mac, in `content/`. Edit them, then commit and push with your usual
git setup. Quest changes apply in game with `#reloadquest`; map changes need the zone restarted.

On each `docker compose up`, `content-init` updates a clone **only** when it has no uncommitted
changes, no untracked files and no unpushed commits, and GitHub is simply ahead
(fast-forward). In every other case it leaves the folder exactly as it is and says why in
`docker compose logs content-init`. Set `CONTENT_AUTO_PULL=false` to turn updates off entirely.

## Updating the server code

```sh
docker compose build     # picks up new commits on SERVER_REF (default master)
docker compose up -d     # restarts the services that use the new image
```

To build another branch, set `SERVER_REF` in `.env` (for example a PR branch), then build again.
World applies pending database updates automatically when it starts.

## Ports

| Port | Use |
|---|---|
| UDP 5996 | Trilogy login |
| UDP 9000 | World |
| UDP 1200-1332 | Static zone ports (`launcher_zones`) |
| UDP 7000-7049 | Dynamic zones (`ZONE_PORT_LOW` / `ZONE_PORT_HIGH`) |
| TCP 127.0.0.1:9001 | World telnet console (this Mac only) |
| TCP 127.0.0.1:3307 | MariaDB (this Mac only) |

All game ports are published 1:1, because the client is told to connect to `EQ_PUBLIC_IP` on the
port the server picked.

## Starting over

`docker compose down -v` deletes the database volume. Only do this when you mean to re-import from
`import/` on the next `up`; take a backup first with `./eqctl backup`.
