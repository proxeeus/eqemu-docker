#!/usr/bin/env bash
# ./eqctl visualeq: builds VisualEQ as a native Mac app (drawn by the Mac's graphics chip), points
# it at the Docker database and opens it. Works with macOS's built-in bash 3.2.
#
#   visualeq/                      the git clone, cloned or fast-forwarded under the usual rules
#   visualeq-app/VisualEQ.app      the app; rebuilt here only when the source changed
#   visualeq-data/zones            decoded zones
#   ~/Library/Application Support/VisualEQ   settings, uncommitted edits, crash log
#
# .NET runs in a container, so the Mac needs nothing installed besides Docker and Apple's command
# line tools (the same ones that provide git).
set -euo pipefail
cd "$(dirname "$0")/../.."
ROOT=$PWD
SRC=$ROOT/visualeq
OUT=$ROOT/visualeq-app
APP=$OUT/VisualEQ.app
ZONES=$ROOT/visualeq-data/zones
SETTINGS="$HOME/Library/Application Support/VisualEQ/settings.json"
DOTNET_IMAGE=mcr.microsoft.com/dotnet/sdk:10.0
# Same commit as in docker/visualeq/Dockerfile: Dear ImGui 1.53, which ImGui.NET 0.4.6 needs.
CIMGUI_COMMIT=90f62f1fc999b5986cec8b7dcdbc541fa6469818

say() { echo "[visualeq] $*"; }
die() { echo "[visualeq] ERROR: $*" >&2; exit 1; }
envval() { local v; v="$(grep "^$1=" .env | tail -1 | cut -d= -f2- || true)"; echo "${v:-$2}"; }

[ "$(uname -s)" = Darwin ] || die "this builds a Mac app; see README.md for the other ways to run VisualEQ."
case "$(uname -m)" in arm64) RID=osx-arm64 ;; *) RID=osx-x64 ;; esac
xcrun --find clang++ >/dev/null 2>&1 || die "Apple's command line tools are missing. Run: xcode-select --install"
for tool in docker git jq; do command -v $tool >/dev/null || die "$tool is missing."; done

# --- source ---------------------------------------------------------------------
SYNC_AUTO_PULL="$(envval WEB_AUTO_PULL true)"
GITHUB_TOKEN="$(envval GITHUB_TOKEN '')"
# shellcheck source=../git-sync.sh
source docker/git-sync.sh
sync_repo visualeq "$(envval VISUALEQ_REPO https://github.com/proxeeus/visualeq.git)" \
    "$(envval VISUALEQ_REF master)" "$SRC"
[ -f "$SRC/VisualEQ/VisualEQ.csproj" ] || die "no VisualEQ source in $SRC"
[ -f "$SRC/Engine/MacGameWindow.cs" ] || die "this version of VisualEQ has no Mac support. Update ./visualeq."

# --- build ----------------------------------------------------------------------
build_cimgui() { # ImGui.NET ships this library for Intel only
    local lib="$OUT/cimgui-$CIMGUI_COMMIT-$(uname -m).dylib" tmp
    if [ ! -f "$lib" ]; then
        say "building cimgui..."
        tmp="$(mktemp -d)"
        git clone --quiet https://github.com/cimgui/cimgui.git "$tmp/src"
        git -C "$tmp/src" checkout --quiet "$CIMGUI_COMMIT"
        git -C "$tmp/src" submodule --quiet update --init
        (cd "$tmp/src" && clang++ -mmacosx-version-min=11.0 -O2 -fno-threadsafe-statics -w -dynamiclib \
            -install_name @rpath/cimgui.dylib -o "$tmp/cimgui.dylib" \
            $(ls cimgui/*.cpp *.cpp 2>/dev/null) imgui/imgui.cpp imgui/imgui_draw.cpp imgui/imgui_demo.cpp)
        mv "$tmp/cimgui.dylib" "$lib"
        rm -rf "$tmp"
    fi
    cp "$lib" "$1/cimgui.dylib"
}

build_app() {
    local new="$OUT/new" bin
    rm -rf "$new"
    bin="$new/VisualEQ.app/Contents/MacOS"
    mkdir -p "$bin" "$new/VisualEQ.app/Contents/Resources"
    say "compiling $(git -C "$SRC" describe --always --dirty) (the first time also downloads .NET)..."
    # Compiled from a copy, so no bin/ and obj/ folders land in your clone.
    docker run --rm -v "$SRC":/src:ro -v "$bin":/out -v eqemu-visualeq-nuget:/root/.nuget \
        -e DOTNET_CLI_TELEMETRY_OPTOUT=1 -e DOTNET_NOLOGO=1 "$DOTNET_IMAGE" bash -c '
            mkdir /build && cd /src && tar -c --exclude=.git --exclude=bin --exclude=obj . | tar -x -C /build
            dotnet publish /build/VisualEQ/VisualEQ.csproj -c Release -r '"$RID"' --self-contained true \
                -p:VisualEQMac=true -p:DebugType=embedded -o /out -nologo -v quiet -p:WarningLevel=0 -clp:ErrorsOnly' \
        || return 1
    build_cimgui "$bin"
    sips -s format icns "$SRC/VisualEQ/VisualEQ.ico" --out "$new/VisualEQ.app/Contents/Resources/VisualEQ.icns" >/dev/null 2>&1 || true
    # visualeq:// is what the link on the web tools page opens.
    cat > "$new/VisualEQ.app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>com.proxeeus.visualeq</string>
    <key>CFBundleName</key><string>VisualEQ</string>
    <key>CFBundleExecutable</key><string>VisualEQ</string>
    <key>CFBundleIconFile</key><string>VisualEQ</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>11.0</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>CFBundleURLTypes</key>
    <array><dict>
        <key>CFBundleURLName</key><string>VisualEQ</string>
        <key>CFBundleURLSchemes</key><array><string>visualeq</string></array>
    </dict></array>
</dict>
</plist>
PLIST
    # Apple silicon only runs signed programs; "-" signs for this Mac without a certificate.
    codesign --force --sign - "$bin"/*.dylib 2>/dev/null
    cp "$bin/VisualEQ" "$new/exe" && codesign --force --sign - --identifier com.proxeeus.visualeq "$new/exe" 2>/dev/null \
        && mv "$new/exe" "$bin/VisualEQ"
    echo "$1" > "$new/VisualEQ.app/Contents/Resources/source-id"
    rm -rf "$APP" && mv "$new/VisualEQ.app" "$APP" && rm -rf "$new"
}

running() { pgrep -f "$APP/Contents/MacOS/VisualEQ" >/dev/null; }

mkdir -p "$OUT" "$ZONES"
id="$( (cd "$SRC" && find . \( -name .git -o -name bin -o -name obj \) -prune -o -type f ! -name '*.md' -print0 | sort -z | xargs -0 shasum;
        cat "$ROOT/docker/visualeq/mac-app.sh") | shasum | cut -d' ' -f1)"
if [ "$(cat "$APP/Contents/Resources/source-id" 2>/dev/null)" = "$id" ]; then
    say "source unchanged, using the existing app."
elif running; then
    say "VisualEQ is open, so the changed source wasn't built. Quit it and run this again."
elif ! build_app "$id"; then
    rm -rf "$OUT/new"
    [ -d "$APP" ] || die "VisualEQ doesn't compile (errors above)."
    say "The source doesn't compile (errors above). Opening the last version that did."
fi

# --- settings -------------------------------------------------------------------
# Database and client folder always come from .env; everything else is yours to change in the app.
if ! running; then
    client="$(envval EQ_CLIENT_DIR ./eq-client)"
    case "$client" in /*) ;; *) client="$ROOT/${client#./}" ;; esac
    ls "$client"/*_obj.s3d >/dev/null 2>&1 \
        || say "No EverQuest client files in '$client'. Set EQ_CLIENT_DIR in .env to decode zones."
    mkdir -p "$(dirname "$SETTINGS")"
    jq -e . "$SETTINGS" >/dev/null 2>&1 || echo '{}' > "$SETTINGS"
    (
        umask 077
        DB_NAME="$(envval DB_NAME '')" DB_USER="$(envval DB_USER '')" DB_PASSWORD="$(envval DB_PASSWORD '')" \
        DB_PORT="$(envval DB_HOST_PORT 3307)" CLIENT="$client" ZONES="$ZONES" \
        jq '.Database = ((.Database // {ConnectionTimeout: 10}) + {Server: "127.0.0.1", Port: (env.DB_PORT | tonumber),
                Database: env.DB_NAME, Username: env.DB_USER, Password: env.DB_PASSWORD})
            | .EqInstallPath = env.CLIENT | .ConvertedAssetsPath //= env.ZONES' "$SETTINGS" > "$SETTINGS.tmp"
    ) && mv "$SETTINGS.tmp" "$SETTINGS"
    [ -n "$(docker compose ps -q --status running db 2>/dev/null)" ] \
        || say "The database isn't running, so spawns won't load. Start it with: docker compose up -d"
fi

open "$APP"
say "opened. Next time you can also use the VisualEQ link on the web tools page, or keep it in the Dock."
