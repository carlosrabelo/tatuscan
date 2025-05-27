# TatuScan Deploy

Packaging and ops for **api** + **web**.

Português: [README-PT.md](README-PT.md).

## Production (Docker host over SSH)

Server-side Compose: `/opt/make/tatuscan/` (outside this repo). Images: `carlosrabelo/tatuscan-*:latest`.

Host comes from required **`HOST`**:

```bash
make stack-push
make deploy HOST=d051
# or both:
make release HOST=d051
```

Optional: `DEPLOY_DIR=/opt/make/tatuscan` (default).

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
make pack-k8s
# or: make -C deploy k8s-deploy
```

Manifests under [k8s/](k8s/).

## Systemd (rare — bare-metal)

Not part of the daily path (lab = `make local-start` / `make stack-start`; production = `make deploy HOST=…`).

```bash
make -C deploy systemd-install
make -C deploy systemd-uninstall
# also delete DB/logs: make -C deploy systemd-uninstall PURGE=1
```
