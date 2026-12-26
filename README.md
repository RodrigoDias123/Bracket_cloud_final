# Bracket on Kubernetes

## Application

[Bracket](https://github.com/evroon/bracket) is a self-hosted tournament manager. Users sign up,
create clubs and tournaments, add players and teams, and schedule matches.

This repository builds it from source and runs it on Kubernetes. Terraform creates the cluster and
deploys everything, in two environments: `dev` and `prod`.

| | |
|---|---|
| Upstream | https://github.com/evroon/bracket |
| Version | tag `v3.0.0-rc1`, commit `1522734d2c71e1ed0f41c71c55b1d6b5a4a3662d` |
| Licence | AGPL-3.0, kept in [src/LICENSE](src/LICENSE) |

```mermaid
flowchart LR
    browser["Browser<br/>localhost:8080"]
    subgraph cluster["minikube cluster"]
        subgraph envoyns["namespace envoy-gateway-system"]
            envoy["Envoy proxy<br/>port 80"]
        end
        subgraph ns["namespace bracket"]
            frontend["frontend<br/>nginx, port 8080"]
            api["api<br/>FastAPI, port 8400"]
            job["setup Job<br/>runs once per API version"]
            db[("db<br/>PostgreSQL, port 5432")]
        end
    end
    browser -->|port-forward| envoy
    envoy -->|"/"| frontend
    envoy -->|"/api"| api
    api --> db
    job -->|migrations| db
```

| Component | Source | Port | Depends on |
|---|---|---|---|
| frontend | `src/frontend` (React, Vite), served by nginx | 8080 | The API, called from the browser at `/api` |
| api | `src/backend` (FastAPI, gunicorn) | 8400 | The database, already migrated by the setup Job |
| db | Official image `postgres:18.6-alpine` | 5432 | A persistent volume |

The frontend Pod never calls the API. It only serves static files: the JavaScript runs in the
browser, which reaches both the site and the API through the Gateway.

## Prerequisites

The repository includes a dev container with every tool in the right version. On your machine you need:

- Docker, with at least 10 GB of memory available. The `prod` cluster alone uses 8 GB.
- VS Code with the Dev Containers extension.
- An internet connection, to download the images, the charts and the Terraform providers.

Clone the repository, open the folder in VS Code and choose **Dev Containers: Reopen in Container**
from the command palette:

```bash
git clone https://github.com/RodrigoDias123/Bracket_cloud_final.git
code Bracket_cloud_final
```

Then check the tools, in a terminal inside the dev container. The last line must be `Ambiente pronto.`
("environment ready"):

```bash
bash .devcontainer/setup.sh
```

The project was tested with these versions:

| Tool | Version |
|---|---|
| Docker | 29.10.2 |
| Docker Compose | 2.40.3 |
| minikube | 1.39.0 |
| kubectl | 1.37.2 |
| Helm | 4.3.3 |
| Terraform | 1.17.3 (the configurations require `~> 1.17.0`) |
| Trivy | 0.77.0 |

All the commands in this README are for a Bash terminal inside the dev container.

## Build

Run these commands from the repository root. The build context of both images is `src/`.
This step is optional for the deployment, because Terraform builds the images again with its own tags.

```bash
docker build -f api/Dockerfile -t bracket-api:1.0 src
docker build -f frontend/Dockerfile -t bracket-frontend:1.0 src
```

Both images were scanned with Trivy 0.77.0 on 2026-12-22. The reports are in
[trivy-api.txt](trivy-api.txt) and [trivy-frontend.txt](trivy-frontend.txt).

```bash
trivy image bracket-api:1.0 > trivy-api.txt
trivy image bracket-frontend:1.0 > trivy-frontend.txt
```

## Run locally

Docker Compose runs the database, the API and the frontend on your machine. Run these
commands from the repository root.

1. Create your `.env` from the example. These commands replace each `change-me` with a random value:

   ```bash
   cp .env.example .env
   sed -i "s/^POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=$(openssl rand -hex 16)/" .env
   sed -i "s/^JWT_SECRET=.*/JWT_SECRET=$(openssl rand -hex 32)/" .env
   sed -i "s/^ADMIN_PASSWORD=.*/ADMIN_PASSWORD=$(openssl rand -hex 16)/" .env
   ```

2. Build the images and start the services:

   ```bash
   docker compose up --build -d
   ```

3. Check that the three services are `healthy` and that the API answers `"ping"`:

   ```bash
   docker compose ps
   curl http://localhost:8400/api/ping
   ```

4. Open http://localhost:3000. Create an account, or log in with `ADMIN_EMAIL` and
   `ADMIN_PASSWORD` from your `.env`.

   The sign-up page always shows "Account creation is disabled". This text is fixed in the upstream
   code: tick "I am human" and the registration works.

Each service starts only when the one it depends on is healthy: database, then API, then frontend.

To stop the services and keep the data, run `docker compose down`. To delete the data as well,
run `docker compose down -v`.

PostgreSQL reads its password only when the volume is created. If you create a new `.env` later, run
`docker compose down -v` first, or the API cannot log in to the database.

## Deploy

## Verify

## Clean up

## Design decisions

## AI usage
