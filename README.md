# NFS-Ganesha in a container

User-space NFS server based on `debian:trixie-slim` and the Debian `nfs-ganesha` packages.
Two backends (FSAL):

* **VFS** (default) – exports a real directory, usually a volume mounted on `/export`.
* **MEM** – in-memory filesystem, data is lost on restart. Useful for tests.

## Quick start

NFSv4 only (recommended, one port):

```bash
docker run -d --name nfs \
  --cap-add DAC_READ_SEARCH \
  -v /srv/share:/export \
  -p 2049:2049 \
  -e GANESHA_CLIENTS="192.168.1.0/24" \
  ghcr.io/<owner>/nfs-ganesha
```

```bash
mount -t nfs4 <host>:/ /mnt
```

In-memory test server:

```bash
docker run -d -p 2049:2049 -e GANESHA_FSAL=MEM ghcr.io/<owner>/nfs-ganesha
```

NFSv3 + v4 (needs the RPC ports too):

```bash
docker run -d --cap-add DAC_READ_SEARCH -v /srv/share:/export \
  -e GANESHA_NFS_PROTOCOLS="3, 4" -e GANESHA_TRANSPORTS="UDP, TCP" \
  -p 2049:2049 -p 111:111 -p 111:111/udp -p 20048:20048 -p 20048:20048/udp \
  -p 32803:32803 -p 32803:32803/udp -p 662:662 -p 662:662/udp \
  ghcr.io/<owner>/nfs-ganesha
```

### Notes

* The VFS backend uses `open_by_handle_at()`, which needs `CAP_DAC_READ_SEARCH`.
  If the server still fails to export, check the logs; `--privileged` can help to diagnose.
* Export a bind mount or a named volume. The container's own overlay filesystem
  is usually not exportable.
* Owners are sent as numeric uid/gid, so no idmapd or NFSv4 domain setup is needed.
* The default is `root_squash`. Set `GANESHA_SQUASH=no_root_squash` if clients must write as root.

## Environment variables

| Variable | Default | Description |
|---|---|---|
| `GANESHA_FSAL` | `VFS` | `VFS` or `MEM` |
| `GANESHA_EXPORT` | `/export` | Exported path |
| `GANESHA_PSEUDO_PATH` | `/` | NFSv4 pseudo path (what clients mount) |
| `GANESHA_EXPORT_ID` | `77` | Export id |
| `GANESHA_CLIENTS` | `*` | Allowed clients, comma-separated (IPs, CIDRs, hostnames) |
| `GANESHA_ACCESS_TYPE` | `RW` | `RW`, `RO` or `None` for those clients |
| `GANESHA_SQUASH` | `root_squash` | `root_squash`, `no_root_squash`, `all_squash` |
| `GANESHA_ANON_UID` / `GANESHA_ANON_GID` | `65534` | Uid/gid used for squashed users |
| `GANESHA_SECTYPE` | `sys` | Security flavour |
| `GANESHA_NFS_PROTOCOLS` | `4` | `4` or `3, 4` |
| `GANESHA_TRANSPORTS` | `TCP` | `TCP` or `UDP, TCP` |
| `GANESHA_GRACELESS` | `true` | Skip the NFSv4 grace period at start |
| `GANESHA_LEASE_LIFETIME` | `60` | NFSv4 lease time (s) |
| `GANESHA_NFS_PORT` / `GANESHA_MNT_PORT` / `GANESHA_NLM_PORT` / `GANESHA_STATD_PORT` | `2049` / `20048` / `32803` / `662` | Fixed ports |
| `GANESHA_LOGLEVEL` | `EVENT` | `FATAL` … `FULL_DEBUG` |
| `GANESHA_LOGFILE` | `/dev/stdout` | Log destination |
| `GANESHA_OPTIONS` | – | Extra `ganesha.nfsd` options |
| `GANESHA_CONFIGFILE` | `/etc/ganesha/ganesha.conf` | Config file path |
| `GANESHA_BOOTSTRAP_CONFIG` | `yes` | `no` = use your own mounted config file |
| `STARTUP_SCRIPT` | – | Script run before the services start |

## Credits

* [apnar/docker-image-nfs-ganesha](https://github.com/apnar/docker-image-nfs-ganesha)
* [janeczku/docker-nfs-ganesha](https://github.com/janeczku/docker-nfs-ganesha)
* [vasilev/nfs-ganesha](https://github.com/vasilev)
