# LazyArr

> Personal Infrastructure-as-Code (**Terraform + Ansible + Docker Compose**) repository for provisioning a lazy, all-in-one self-hosted `*arr` media stack on my personal Proxmox VE server. All personal IPs, hostnames, paths, and credentials are excluded and replaced with generic placeholders.

16-service Docker Compose media stack deployed inside **one unprivileged Debian 13 LXC** on Proxmox VE 9:
- **Zero `:latest` tags** — every Docker image, Terraform provider, and Ansible collection is pinned.
- **Direct local bind-mount** (`/tank/subvol-100-disk-0 → /mnt/storage`, stack uses `/mnt/storage/media`) — full local disk speed, instant hardlinks, zero NFS overhead.
- **Shared host-owned NVIDIA GPU (NVENC)** for Jellyfin alongside other GPU-sharing LXCs.
- **VPN-locked torrenting** — qBittorrent shares Gluetun's network namespace (`wg-easy` WireGuard kill-switch).
- **100% declarative Traefik + Homepage** — zero manual reverse-proxy setup.

> **Prefer a visual walkthrough?** Open [setup-deck.html](./setup-deck.html) in your browser for an interactive setup deck with live variable substitution, arrow-key navigation, and auto-checked copy buttons.

---

## Services (All Pinned)

| Category | Service | Pinned Image | Traefik URL | Internal URL |
| :--- | :--- | :--- | :--- | :--- |
| **Proxy** | Traefik | `traefik:v3.8.3` | `http://traefik.<BASE_DOMAIN>` | `http://traefik:8080` |
| **Dashboard** | Homepage | `ghcr.io/gethomepage/homepage:v2.10.0` | `http://<BASE_DOMAIN>` | `http://homepage:3000` |
| **VPN** | Gluetun | `qmcgaw/gluetun:v3.41.3` | *(gateway)* | `http://gluetun:8080` *(qBit)* |
| **Downloader** | qBittorrent | `lscr.io/linuxserver/qbittorrent:5.3.1_v2.1.3-ls494` | `http://qbit.<BASE_DOMAIN>` | `http://gluetun:8080` |
| **Soulseek** | slskd | `slskd/slskd:0.26.2` | `http://slskd.<BASE_DOMAIN>` | `http://gluetun:5030` |
| **Music Bridge** | Soularr | `mrusse08/soularr:v1.2.3` | *(worker)* | *(Lidarr ↔ slskd)* |
| **Indexer** | Prowlarr | `lscr.io/linuxserver/prowlarr:3.1.0.5799-ls173` | `http://prowlarr.<BASE_DOMAIN>` | `http://prowlarr:9696` |
| **CF Solver** | FlareSolverr | `alexfozor/flaresolverr:pr-1300` | *(internal)* | `http://flaresolverr:8191` |
| **Cleanup** | Cleanuparr | `ghcr.io/cleanuparr/cleanuparr:2.11.1` | `http://cleanuparr.<BASE_DOMAIN>` | `http://cleanuparr:11011` |
| **TV** | Sonarr | `lscr.io/linuxserver/sonarr:4.0.20.3014-ls329` | `http://sonarr.<BASE_DOMAIN>` | `http://sonarr:8989` |
| **Movies** | Radarr | `lscr.io/linuxserver/radarr:7.0.3.10918-ls331` | `http://radarr.<BASE_DOMAIN>` | `http://radarr:7878` |
| **Music** | Lidarr | `lscr.io/linuxserver/lidarr:3.1.6.5079-ls53` | `http://lidarr.<BASE_DOMAIN>` | `http://lidarr:8686` |
| **Subtitles** | Bazarr | `lscr.io/linuxserver/bazarr:version-v1.6.3` | `http://bazarr.<BASE_DOMAIN>` | `http://bazarr:6767` |
| **Streaming** | Jellyfin | `jellyfin/jellyfin:12.4` | `http://jellyfin.<BASE_DOMAIN>` | `http://jellyfin:8096` |
| **Requests** | Seerr *(Jellyseerr)* | `ghcr.io/seerr-team/seerr:v3.5.2` | `http://seerr.<BASE_DOMAIN>` | `http://seerr:5055` |
| **Music UI** | Navidrome | `navidrome/navidrome:0.65.0` | `http://music.<BASE_DOMAIN>` | `http://navidrome:4533` |

---

## Storage Layout (Zero Double Space via Hardlinks)

A local Proxmox host path / ZFS subvolume (e.g. `/tank/subvol-100-disk-0`) is bind-mounted into the LXC at `/mnt/storage` (`mp0`), and the stack uses `/mnt/storage/media`:

```text
/mnt/storage/media/          # Mounted as /data inside qBittorrent + *arr
├── torrents/{movies,tv,music}
├── movies/                  # Radarr & Jellyfin: /data/movies
├── tv/                      # Sonarr & Jellyfin: /data/tv
└── music/                   # Lidarr: /data/music | Navidrome: /music
```

> **ZFS Safety:** If your bind-mounted subvolume belongs to another LXC (e.g. a NAS/Samba container), never delete that owning container without detaching the mount point first.

---

## Automated Deploy (Terraform + Ansible)

### 1. One-Time Prep on Proxmox VE 9 Host Shell

```bash
# Create least-privilege Terraform API user/token (PVE 9 omits removed VM.Monitor)
pveum user add terraform@pve
pveum role add TerraformLXC -privs "Datastore.AllocateSpace Datastore.Audit SDN.Use VM.Allocate VM.Audit VM.Config.CPU VM.Config.Disk VM.Config.Memory VM.Config.Network VM.Config.Options VM.PowerMgmt"
pveum acl modify / -user terraform@pve -role TerraformLXC
pveum user token add terraform@pve lazyarr --privsep=0

# Download Debian 13 LXC template
pveam update
pveam download local debian-13-standard_13.6-1_amd64.tar.zst

# Grant unprivileged LXC root (100000) + Docker PUID 1000 (101000) rwx via ZFS POSIX ACLs
# (Non-destructive — keeps existing NAS/Samba ownership untouched; adjust pool/subvol path)
apt install -y acl
zfs set acltype=posixacl xattr=sa tank/subvol-100-disk-0
mkdir -p /tank/subvol-100-disk-0/media
setfacl -m u:100000:rx,u:101000:rx /tank/subvol-100-disk-0
setfacl -R -m u:100000:rwx,u:101000:rwx,d:u:100000:rwx,d:u:101000:rwx /tank/subvol-100-disk-0/media
```

Ensure your control machine's SSH public key is in `/root/.ssh/authorized_keys` on the Proxmox host (`ssh-copy-id root@<PROXMOX_IP>`), and your matching host NVIDIA `.run` installer is available on the host (e.g. `/root/NVIDIA-Linux-x86_64-550.xx.xx.run`).

### 2. Provision & Deploy from Your Control Machine

```bash
# macOS: Terraform lives in HashiCorp's tap (removed from Homebrew core)
brew tap hashicorp/tap
brew install hashicorp/tap/terraform ansible

# 1) Terraform: create unprivileged Debian 13 LXC (default: 2c / 4 GB RAM + 2 GB swap / 20 GB thin disk)
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
# IMPORTANT: set proxmox_node to your exact Proxmox hostname (check `hostname` on the host)
nano terraform/terraform.tfvars
make tf-init && make tf-apply

# 2) Ansible: configure inventory, vars & encrypted Vault secrets
cp ansible/inventory/hosts.yml.example ansible/inventory/hosts.yml
cp ansible/inventory/group_vars/all/vars.yml.example ansible/inventory/group_vars/all/vars.yml
cp ansible/inventory/group_vars/all/vault.yml.example ansible/inventory/group_vars/all/vault.yml
nano ansible/inventory/hosts.yml ansible/inventory/group_vars/all/vars.yml ansible/inventory/group_vars/all/vault.yml
ansible-vault encrypt ansible/inventory/group_vars/all/vault.yml

# 3) Deploy end-to-end (Proxmox host -> Media LXC -> VPN + GPU verify)
make galaxy
make deploy
```

Re-deploy anytime after editing `docker-compose.yml`, `homepage/*.yaml`, or `vault.yml`:
```bash
make lxc && make verify
```

---

## Local DNS Setup (UniFi / Router or `nip.io`)

1. In your router (e.g. UniFi Network → **Settings → Policy Engine → Create Policy → DNS → Host (A)**), add A records pointing to your Media LXC IP (e.g. `192.168.1.50`) for `<BASE_DOMAIN>` (`home.lan`) and each subdomain (`jellyfin.`, `seerr.`, `music.`, `sonarr.`, `radarr.`, `lidarr.`, `bazarr.`, `prowlarr.`, `cleanuparr.`, `qbit.`, `traefik.`).
   - *Zero-DNS shortcut:* set `base_domain: "192-168-1-50.nip.io"` (your LXC IP with dashes) in `vars.yml` and run `make lxc`.
2. Flush macOS DNS cache after adding records:
   ```bash
   sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder
   ```

---

## Post-Deploy App Wiring

1. **qBittorrent (`http://qbit.<BASE_DOMAIN>`)**:
   - Temp password: `docker logs qbittorrent | grep -i password`
   - **Settings → Advanced → Network interface:** `tun0` (double kill-switch).
   - **Settings → Web UI:** disable *Host header validation* if Traefik returns `401`.
   - **Settings → Downloads:** set **Default Torrent Management Mode = Automatic**, Default Save Path `/data/torrents`, **Save**.
   - **Main screen left sidebar → right-click Categories → Add category:** `movies`, `tv`, `music`.
2. **Prowlarr (`http://prowlarr.<BASE_DOMAIN>`)**:
   - **Settings → Indexers → + Add Indexer Proxy → FlareSolverr:** Host `http://flaresolverr:8191`, Tag `flaresolverr`.
   - **Settings → Apps:** Prowlarr Server `http://prowlarr:9696`; connect Sonarr (`http://sonarr:8989`), Radarr (`http://radarr:7878`), Lidarr (`http://lidarr:8686`).
3. **Sonarr / Radarr / Lidarr**:
   - Root folders: `/data/tv`, `/data/movies`, `/data/music`.
   - Download client: qBittorrent → Host `gluetun`, Port `8080`, matching category (`tv` / `movies` / `music`).
4. **Bazarr (`http://bazarr.<BASE_DOMAIN>`)**:
   - Connect Sonarr (`http://sonarr:8989`) & Radarr (`http://radarr:7878`). **Leave Path Mappings empty** (`/data` matches 1:1). Do **not** route Bazarr through Gluetun.
   - **Settings → Providers:** add `opensubtitlescom`, `Subdl`, `Podnapisi`, `Gestdown`, `YIFY Subtitles`.
   - **Settings → Languages:** create a Language Profile, toggle **Default Settings** ON for Series & Movies, and **Save** (use *Mass Edit* for already-imported titles).
5. **Cleanuparr (`http://cleanuparr.<BASE_DOMAIN>`)**:
   - **Media Managers:** connect Sonarr (`http://sonarr:8989`), Radarr (`http://radarr:7878`), Lidarr (`http://lidarr:8686`).
   - **Download Clients:** connect qBittorrent (`http://gluetun:8080`).
   - Enable **Queue Cleaner** and **Malware Blocker** (Arr Blocklists → toggle Sonarr/Radarr/Lidarr ON as **Blacklist** with `https://cleanuparr.pages.dev/static/blacklist_permissive`).
6. **Jellyfin (`http://jellyfin.<BASE_DOMAIN>`)**:
   - Libraries: `/data/movies`, `/data/tv`.
   - **Dashboard → Playback → Transcoding:** **NVIDIA NVENC**, enable codecs supported by your GPU + *Enable hardware tone mapping* (keep Trickplay off on small disks).
7. **Seerr (`http://seerr.<BASE_DOMAIN>`)**:
   - Connect Jellyfin (`http://jellyfin:8096`), Sonarr (`http://sonarr:8989`), Radarr (`http://radarr:7878`). *(First-boot DB setup takes ~60 s before becoming healthy.)*
8. **Navidrome (`http://music.<BASE_DOMAIN>`)**: reads `/music` automatically.
9. **slskd + Soularr (`http://slskd.<BASE_DOMAIN>`)**:
   - Add `vault_slskd_slsk_username` / `vault_slskd_slsk_password` (any unused Soulseek login—auto-registers), `vault_slskd_web_pass`, `vault_slskd_api_key` (`openssl rand -hex 24`, >= 16 chars), and `vault_homepage_lidarr_key` (Lidarr → Settings → General) to `vault.yml`, then run `make lxc`.
   - Search artists/albums inside **Lidarr** (mark Wanted) and Soularr automatically grabs FLAC/MP3 via `slskd` (over Gluetun VPN) and imports into `/data/music`. Use `http://slskd.<BASE_DOMAIN>` directly for manual rare-track searches.

---

## Battle-Tested Gotchas & Troubleshooting

| Symptom | Cause | Fix Already Applied / Action |
| :--- | :--- | :--- |
| `brew install terraform` not found | HashiCorp Terraform moved out of Homebrew core | Use `brew tap hashicorp/tap && brew install hashicorp/tap/terraform ansible`. |
| Terraform HTTP 500 `hostname lookup 'pve' failed` | Proxmox node isn't named `pve` | Set `proxmox_node` in `terraform.tfvars` to exact `hostname`. |
| `Permission denied` writing shared media dir from LXC | Unprivileged LXC maps `root`→`100000`, `1000`→`101000` | Apply ZFS POSIX ACLs (`setfacl`) for `100000` & `101000` on host (step 1 above). |
| NVIDIA `.run` hangs on `Uncompressing...` in LXC | `/tmp` is small `tmpfs`/`noexec` + hidden prompts under `--silent` | Uses `--tmpdir /root/nvtmp --no-kernel-modules --no-questions --ui=none --no-install-compat32-libs --silent` in [01-proxmox-host.yml](./ansible/playbooks/01-proxmox-host.yml). |
| Docker/Jellyfin can't open GPU or `nvidia-smi` missing with `no-cgroups = true` | `no-cgroups = true` skips Docker's cgroupv2 device allowlist; missing `utility` skips `nvidia-smi` | Jellyfin in [docker-compose.yml](./docker-compose.yml) includes **both** `devices:` (`/dev/nvidia*`) **and** `deploy:` (`capabilities: [gpu, compute, video, utility]`). |
| Gluetun `unhealthy` / `lookup ... i/o timeout` even though `wg-easy` shows "connected" | Missing `PresharedKey`, wrong/IPv6 `wg_client_address`, cloud VPS MTU, or DoT port 853 | Set exact IPv4-only `wg_client_address` (e.g. `10.8.0.2/32`) + `vault_wg_preshared_key`; Compose sets `WIREGUARD_MTU=1280`, `DOT=off`, `DNS_ADDRESS=1.1.1.1`. |
| Client on another VLAN can't reach qBittorrent | Gluetun kill-switch drops unlisted VLANs | List all client VLANs comma-separated in `local_subnet` (never `10.0.0.0/8`—overlaps `10.8.0.x`). |
| All Homepage Docker status dots are red | Homepage `su-exec $PUID:$PGID` drops `group_add` | Ansible detects `/var/run/docker.sock` GID → `PGID=${DOCKER_GID}` on Homepage. |
| `dig` / `curl` works on `*.home.lan`, but browser fails | Browser Secure DNS (DoH), macOS Local Network block, HTTPS auto-upgrade, or stale DNS cache | Turn off browser Secure DNS, allow browser in **macOS Privacy → Local Network**, use `http://`, flush DNS (`dscacheutil` + `chrome://net-internals/#dns`). |
| `lscr.io` pull error `retry-after: ...µs` | Pulling 14 images at once briefly trips rate limit | [02-media-lxc.yml](./ansible/playbooks/02-media-lxc.yml) retries `docker compose up` 3× automatically. |
