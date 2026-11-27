# Mendix CLI 11.16.1 (linux-amd64 or linux-arm64) runner for the HAM kit's container mode (project-bin/mendix-container.sh).
# Build:  docker build --platform linux/$(uname -m | sed 's/x86_64/amd64/;s/aarch64/arm64/') -t ham-linux:11.16.1 \
#           -f <toolkit>/project-bin/ham-linux.Dockerfile <toolkit>/project-bin
# Field-run 2026-11-27 on Linux x86_64 (Docker 29.9.3, cgroup v1): built in 77 s, 955 MB; base resolved to Ubuntu 26.04,
#   JDK 25.0.5.1, libicu78. arm64 NOT built tonight (the 2026-11-14 colima runs used the previous recipe).
# The image holds NO CLI, NO toolchain and NO token: mendix-container.sh mounts the CLI read-only at /cli and the
# toolchain state (MENDIX_HOME, ~1.6 GB) from $MENDIX_ENGINE_DIR/mx-home-linux, so a rebuild never re-downloads MxBuild.
# libicu: MxBuild (.NET) aborts without it (exit 134); -dev because the runtime package name carries the ICU version
#   (libicu78 on 26.04) and changes with the base image. libuuid + libfreetype: libSkiaSharp.so has no NEEDED entries
#   for them, so they are preloaded; listed explicitly so a slimmer base cannot drop them under the LD_PRELOAD.
# socat: the port relays. ca-certificates: MxBuild's component host (Deno) loads the system store; a corporate CA goes
#   in through the base image's own hook (mount it under /certificates and set USE_SYSTEM_CA_CERTS=1), never by baking.
ARG BASE=eclipse-temurin:25-jdk
FROM ${BASE}
RUN apt-get update && apt-get install -y --no-install-recommends libicu-dev libuuid1 libfreetype6 fontconfig ca-certificates \
      socat git curl python3 procps \
 && rm -rf /var/lib/apt/lists/*
# multiarch dir (x86_64-linux-gnu / aarch64-linux-gnu) is linked to a fixed name so one image recipe serves both;
# the build fails here, not at the first MxBuild run, when a preloaded library is missing
RUN ln -s /usr/lib/$(uname -m)-linux-gnu /usr/lib/mx-multiarch \
 && test -e /usr/lib/mx-multiarch/libuuid.so.1 && test -e /usr/lib/mx-multiarch/libfreetype.so.6
ENV LD_PRELOAD="/usr/lib/mx-multiarch/libuuid.so.1 /usr/lib/mx-multiarch/libfreetype.so.6" \
    HOME=/home/mx MENDIX_HOME=/mxhome
# HOME and the wrapper's pid dir are outside /tmp (mendix-container.sh mounts the host's temp dir there) and
# world-writable, so the container also runs as the host user (`--user uid:gid`, Linux hosts) without root-owned files.
RUN mkdir -p /home/mx /var/lib/mxw && chmod 1777 /home/mx /var/lib/mxw
# image-rev: mendix-container.sh refuses an older image (rev 1 kept HOME in /tmp) and prints the rebuild command
LABEL ham.image-rev="2"
