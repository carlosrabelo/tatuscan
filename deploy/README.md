# TatuScan Deploy

Packaging and ops for **api** + **web**.

Português: [README-PT.md](README-PT.md).

## Production (Docker host over SSH)

Server-side directory: `/opt/<HOST>/tatuscan/` (populated from `deploy/prod/`). Images: `carlosrabelo/tatuscan-*:latest`.

`deploy/prod/` holds the application-owned production descriptor bundle consumed both by `make deploy HOST=…` and by `ans-docker`:

- [prod/service.yml](prod/service.yml) — service descriptor (containers, images, Compose/Nginx paths, persistent dirs, env defaults)
- [prod/docker-compose.yml](prod/docker-compose.yml) — production Compose (`tatuscan-api` + `tatuscan-web` on `${HOST_NET}`)
- [prod/nginx/tatuscan.conf](prod/nginx/tatuscan.conf) — Nginx reverse proxy vhost (`/client/` → `tatuscan-api:8040`, `/` → `tatuscan-web:8050`)

Host comes from required **`HOST`**:

```bash
make stack-push
make deploy HOST=d051
# or both:
make release HOST=d051
```

Optional: `DEPLOY_DIR=/opt/<HOST>/tatuscan` (default). `make deploy` syncs `deploy/prod/` (preserving existing `data/` and `.env`), ensures `${HOST}-net`, and runs `docker compose pull && up -d --remove-orphans`. Use `ans-docker` when you also want to install/reload the Nginx vhost or manage `.env` variables across hosts.

## Docker lab (this machine)

```bash
make stack-start   # build + up under deploy/docker (ports 8040/8050)
make stack-stop
make stack-logs
```

Compose: [docker/docker-compose.yml](docker/docker-compose.yml).  
Overrides: copy [docker/.env.example](docker/.env.example) → `docker/.env`.

## Kubernetes (optional)

```bash
make -C deploy k8s-deploy
```

Manifests under [k8s/](k8s/). See `make -C deploy help` for all k8s/systemd helpers.

## Systemd (rare — bare-metal)

Not part of the daily path (lab = `make local-start` / `make stack-start`; production = `make deploy HOST=…`).

```bash
make -C deploy systemd-install
make -C deploy systemd-uninstall
# also delete DB/logs: make -C deploy systemd-uninstall PURGE=1
```
