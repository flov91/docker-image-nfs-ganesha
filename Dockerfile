# syntax=docker/dockerfile:1
# User-space NFS server (NFS-Ganesha) on Debian trixie-slim.
# Originally based on apnar/docker-image-nfs-ganesha.

ARG DEBIAN_SUITE=trixie
FROM debian:${DEBIAN_SUITE}-slim

LABEL org.opencontainers.image.title="nfs-ganesha" \
      org.opencontainers.image.description="User-space NFS server (NFS-Ganesha) with VFS and MEM backends" \
      org.opencontainers.image.licenses="LGPL-3.0-or-later" \
      org.opencontainers.image.base.name="debian:trixie-slim"

# nfs-ganesha hard-depends on nfs-common (which pulls rpcbind) and a D-Bus system bus.
# --no-install-recommends keeps everything else out.
RUN set -eux; \
    apt-get update; \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        nfs-ganesha \
        nfs-ganesha-vfs \
        nfs-ganesha-mem \
        dbus \
        tini; \
    rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/* /tmp/* /var/tmp/*; \
    mkdir -p /export /run/dbus /run/rpcbind /var/lib/nfs/ganesha

COPY --chmod=0755 start.sh /usr/local/bin/start.sh

# 2049 NFS | 111 rpcbind | 20048 mountd | 32803 NLM | 662 statd   (all but 2049 are NFSv3 only)
EXPOSE 2049/tcp 111/tcp 111/udp 20048/tcp 20048/udp 32803/tcp 32803/udp 662/tcp 662/udp

VOLUME ["/export"]

# No extra package needed: bash's /dev/tcp checks that the NFS port accepts connections.
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD bash -c '</dev/tcp/127.0.0.1/2049' || exit 1

# tini is PID 1: it reaps the zombies left by rpcbind/statd/dbus and forwards signals.
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/start.sh"]
