# TatuScan Deploy

Empacotamento e operação de **api** + **web**.

English: [README.md](README.md).

## Produção (host Docker via SSH)

Diretório no servidor: `/opt/<HOST>/tatuscan/` (alimentado a partir de `deploy/prod/`). Imagens: `carlosrabelo/tatuscan-*:latest`.

`deploy/prod/` guarda o pacote descritor de produção mantido pela própria aplicação e consumido tanto por `make deploy HOST=…` quanto pelo `ans-docker`:

- [prod/service.yml](prod/service.yml) — descritor do serviço (containers, imagens, caminhos do Compose/Nginx, diretórios persistentes, defaults de env)
- [prod/docker-compose.yml](prod/docker-compose.yml) — Compose de produção (`tatuscan-api` + `tatuscan-web` em `${HOST_NET}`)
- [prod/nginx/tatuscan.conf](prod/nginx/tatuscan.conf) — vhost Nginx (`/client/` → `tatuscan-api:8040`, `/` → `tatuscan-web:8050`)

O host vem da variável **`HOST`** (obrigatória):

```bash
make stack-push
make deploy HOST=d051
# ou tudo:
make release HOST=d051
```

Opcional: `DEPLOY_DIR=/opt/<HOST>/tatuscan` (padrão). `make deploy` sincroniza `deploy/prod/` (preservando `data/` e `.env` existentes), garante a rede `${HOST}-net` e executa `docker compose pull && up -d --remove-orphans`. Use o `ans-docker` quando também quiser instalar/recarregar o vhost do Nginx ou gerenciar o `.env` entre hosts.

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
make -C deploy k8s-deploy
```

Manifestos em [k8s/](k8s/). Veja `make -C deploy help` para todos os helpers de k8s/systemd.

## Systemd (raro — bare-metal)

Não faz parte do fluxo diário (lab = `make local-start` / `make stack-start`; produção = `make deploy HOST=…`).

```bash
make -C deploy systemd-install
make -C deploy systemd-uninstall
# apagar DB/logs: make -C deploy systemd-uninstall PURGE=1
```
