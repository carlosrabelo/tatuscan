# TatuScan Deploy

Empacotamento e operação de **api** + **web**.

English: [README.md](README.md).

## Produção (host Docker via SSH)

Compose no servidor: `/opt/make/tatuscan/` (fora deste repo). Imagens: `carlosrabelo/tatuscan-*:latest`.

O host vem da variável **`HOST`** (obrigatória):

```bash
make stack-push
make deploy HOST=d051
# ou tudo:
make release HOST=d051
```

Opcional: `DEPLOY_DIR=/opt/make/tatuscan` (padrão).

## Lab Docker (esta máquina)

```bash
make stack-start   # build + up em deploy/docker (portas 8040/8050)
make stack-stop
make stack-logs
```

Compose: [docker/docker-compose.yml](docker/docker-compose.yml).  
Overrides: copie [docker/.env.example](docker/.env.example) → `docker/.env`.

## Kubernetes (opcional)

```bash
make pack-k8s
# ou: make -C deploy k8s-deploy
```

Manifestos em [k8s/](k8s/).

## Systemd (raro — bare-metal)

Não faz parte do fluxo diário (lab = `make local-start` / `make stack-start`; produção = `make deploy HOST=…`).

```bash
make -C deploy systemd-install
make -C deploy systemd-uninstall
# apagar DB/logs: make -C deploy systemd-uninstall PURGE=1
```
