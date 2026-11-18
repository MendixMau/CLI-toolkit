# Mendix CLI 11.16.1 (linux-amd64 or linux-arm64) runner for the HAM kit's container mode (project-bin/mendix-container.sh).
# libicu: MxBuild (.NET) aborts without it (exit 134). libuuid + libfreetype: libSkiaSharp.so has no NEEDED entries
# for them, so they are preloaded. socat: the port relays between the container and the Mac.
FROM eclipse-temurin:25-jdk
RUN apt-get update && apt-get install -y --no-install-recommends libicu-dev fontconfig socat git curl python3 procps \
 && rm -rf /var/lib/apt/lists/*
# multiarch dir (x86_64-linux-gnu / aarch64-linux-gnu) is linked to a fixed name so one image recipe serves both
RUN ln -s /usr/lib/$(uname -m)-linux-gnu /usr/lib/mx-multiarch
ENV LD_PRELOAD="/usr/lib/mx-multiarch/libuuid.so.1 /usr/lib/mx-multiarch/libfreetype.so.6" \
    HOME=/tmp/home MENDIX_HOME=/mxhome
RUN mkdir -p /tmp/home /tmp/mxw
