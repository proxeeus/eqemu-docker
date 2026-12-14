# syntax=docker/dockerfile:1
#
# EQEmu server with Trilogy client support (proxeeus/Server), built from source.
# One image runs every process: loginserver, world, zone, eqlaunch, shared_memory, ucs, queryserv.
# It also runs the first-run helpers (db-init, content-init).

ARG DEBIAN_RELEASE=bookworm

# ---------------------------------------------------------------------------
# Build stage
# ---------------------------------------------------------------------------
FROM debian:${DEBIAN_RELEASE} AS toolchain

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential cmake ninja-build git ca-certificates ccache pkg-config \
        libmariadb-dev libmariadb-dev-compat libssl-dev libsodium-dev \
        libperl-dev libluajit-5.1-dev libboost-dev zlib1g-dev uuid-dev libcurl4-openssl-dev \
    && rm -rf /var/lib/apt/lists/*

# Records which commit of ./server was built ("-dirty" when it had uncommitted changes).
# A stage of its own, so git activity in ./server never invalidates the compile below.
FROM toolchain AS server-commit
RUN --mount=type=bind,from=server,target=/src,rw \
    git -c safe.directory='*' -C /src describe --always --dirty --abbrev=12 > /SERVER_COMMIT 2>/dev/null \
        || echo unknown > /SERVER_COMMIT

FROM toolchain AS build

# The source is the local clone in ./server (see `./eqctl build`), passed in by compose as the
# "server" build context. Whatever is in that folder gets compiled, uncommitted edits included.
# Its .git (and any local build/ folder) stays out of the build.
COPY --from=server --exclude=.git --exclude=build . /src
RUN test -f /src/submodules/fmt/CMakeLists.txt \
    || (echo "ERROR: ./server has no submodules checked out; run ./eqctl build (or: git -C server submodule update --init --recursive)" >&2; exit 1)

ARG BUILD_TYPE=RelWithDebInfo
ARG BUILD_JOBS=4
ENV CCACHE_DIR=/ccache

# Runtime opcode tables are taken from the repo (utils/patches, login_util), not from the
# stale 2018 copies in c:\eqemu's root.

# FindMariaDB.cmake looks for a library literally named "libmariadb", which Debian's
# multiarch layout doesn't match; hand CMake the exact paths instead.
RUN --mount=type=cache,target=/ccache \
    set -eux; \
    triplet="$(gcc -dumpmachine)"; \
    cmake -S /src -B /build -G Ninja \
        -DCMAKE_BUILD_TYPE="${BUILD_TYPE}" \
        -DCMAKE_CXX_COMPILER_LAUNCHER=ccache \
        -DCMAKE_C_COMPILER_LAUNCHER=ccache \
        -DEQEMU_BUILD_LOGIN=ON \
        -DEQEMU_BUILD_TESTS=OFF \
        -DEQEMU_BUILD_CLIENT_FILES=OFF \
        -DEQEMU_BUILD_HC=OFF \
        -DEQEMU_BUILD_STATIC=OFF \
        -DMariaDB_INCLUDE_DIR=/usr/include/mariadb \
        -DMariaDB_LIBRARY="/usr/lib/${triplet}/libmariadb.so"; \
    cmake --build /build -j "${BUILD_JOBS}" --target \
        world zone loginserver shared_memory eqlaunch ucs queryserv; \
    mkdir -p /out; \
    for b in world zone loginserver shared_memory eqlaunch ucs queryserv; do cp "/build/bin/$b" /out/; done; \
    find /build/bin -maxdepth 1 -name '*.so*' -exec cp -a {} /out/ \; ; \
    cp /src/utils/patches/*.conf /out/; \
    cp /src/loginserver/login_util/login_opcodes.conf /src/loginserver/login_util/login_opcodes_sod.conf /out/

# ---------------------------------------------------------------------------
# Runtime stage
# ---------------------------------------------------------------------------
FROM debian:${DEBIAN_RELEASE}-slim AS runtime

RUN apt-get update && apt-get install -y --no-install-recommends \
        libmariadb3 libssl3 libsodium23 libluajit-5.1-2 libperl5.36 perl \
        libdbi-perl libdbd-mysql-perl libswitch-perl libjson-perl \
        libuuid1 zlib1g libcurl4 ca-certificates \
        git mariadb-client tini gettext-base jq pv unzip gzip procps gdb-minimal \
    && rm -rf /var/lib/apt/lists/* \
    && git config --system --add safe.directory '*'

RUN useradd --uid 1000 --create-home --shell /bin/bash eqemu \
    && mkdir -p /opt/eqemu/shared /opt/eqemu/logs /opt/eqemu/quests /opt/eqemu/plugins \
                /opt/eqemu/lua_modules /opt/eqemu/maps /content /import \
    && chown -R eqemu:eqemu /opt/eqemu /content

COPY --from=build --chown=eqemu:eqemu /out/ /opt/eqemu/
COPY --from=server-commit /SERVER_COMMIT /opt/eqemu/SERVER_COMMIT
COPY --chmod=0755 docker/ /opt/eqemu-docker/

ENV LD_LIBRARY_PATH=/opt/eqemu
WORKDIR /opt/eqemu
USER eqemu

# tini -g forwards stop signals to the whole process group, so eqlaunch and every
# zone process get SIGTERM on `docker compose stop`.
ENTRYPOINT ["tini", "-g", "--", "/opt/eqemu-docker/entrypoint.sh"]
CMD ["./world"]
