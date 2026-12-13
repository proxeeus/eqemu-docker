# syntax=docker/dockerfile:1
#
# VisualEQ (3D zone / spawn editor, .NET 8 + OpenGL 4.1) streamed to the browser.
# It is a desktop program, so it runs on a virtual display (TigerVNC) drawn by Mesa's software
# OpenGL, and noVNC shows that display in a web page. The web container serves it at /visualeq/.
#
# The .NET SDK stays in the image: entrypoint.sh compiles the ./visualeq clone at every start
# where the source changed, so editing it needs no image rebuild.

ARG DEBIAN_RELEASE=bookworm

# ImGui.NET 0.4.6 ships its native library (cimgui) for x64 only. This is the last cimgui commit
# on Dear ImGui 1.53, the version ImGui.NET 0.4.6 was made for, built for this machine's CPU.
FROM debian:${DEBIAN_RELEASE} AS cimgui
ARG CIMGUI_COMMIT=90f62f1fc999b5986cec8b7dcdbc541fa6469818
RUN apt-get update && apt-get install -y --no-install-recommends g++ git ca-certificates \
    && rm -rf /var/lib/apt/lists/*
RUN set -eux; \
    git clone https://github.com/cimgui/cimgui.git /src; \
    git -C /src checkout -q "${CIMGUI_COMMIT}"; \
    git -C /src submodule update --init; \
    grep -q '"1.53"' /src/imgui/imgui.h; \
    cd /src; \
    g++ -O2 -fPIC -fno-threadsafe-statics -shared -o /cimgui.so \
        $(ls cimgui/*.cpp *.cpp 2>/dev/null) \
        imgui/imgui.cpp imgui/imgui_draw.cpp imgui/imgui_demo.cpp

# .NET 10 has no Debian images anymore. Its SDK also runs on Debian, so it is copied in.
FROM debian:${DEBIAN_RELEASE}-slim AS visualeq
COPY --from=mcr.microsoft.com/dotnet/sdk:10.0 /usr/share/dotnet /usr/share/dotnet
RUN ln -s /usr/share/dotnet/dotnet /usr/local/bin/dotnet \
    && apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates libicu72 libssl3 libstdc++6 \
        tigervnc-standalone-server tigervnc-tools novnc websockify openbox wmctrl iproute2 x11-xkb-utils \
        libgl1 libgl1-mesa-dri libx11-6 libxi6 libxrandr2 libxcursor1 libxinerama1 \
        git jq tini \
    && rm -rf /var/lib/apt/lists/* \
    && git config --system --add safe.directory '*'

# OpenTK 1.x looks for the X11 libraries without a version number (libX11.so), which Debian only
# installs with the -dev packages. Without them it doesn't recognise the display at all.
RUN set -eux; cd "/usr/lib/$(uname -m)-linux-gnu"; \
    for l in X11.so.6 Xi.so.6 Xrandr.so.2 Xcursor.so.1 Xinerama.so.1; do \
        test -e "lib$l"; ln -s "lib$l" "lib${l%.*}"; \
    done

COPY --from=cimgui /cimgui.so /opt/visualeq/native/cimgui.so
COPY docker/visualeq/openbox.xml /opt/visualeq/openbox.xml
COPY docker/visualeq/index.html /opt/visualeq/www/index.html
COPY --chmod=0755 docker/git-sync.sh /opt/eqemu-docker/git-sync.sh
COPY --chmod=0755 docker/visualeq/entrypoint.sh /opt/eqemu-docker/visualeq-entrypoint.sh
RUN ln -s /usr/share/novnc/core /usr/share/novnc/vendor /opt/visualeq/www/ \
    && useradd --uid 1000 --create-home --shell /bin/bash visualeq \
    && mkdir -p /visualeq /build /data/VisualEQ /eq /tmp/.X11-unix \
    && chmod 1777 /tmp/.X11-unix \
    && chown visualeq /visualeq /build /data /data/VisualEQ

ENV XDG_CONFIG_HOME=/data NUGET_PACKAGES=/build/nuget \
    DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
USER visualeq
EXPOSE 6080
ENTRYPOINT ["tini", "--", "/opt/eqemu-docker/visualeq-entrypoint.sh"]
