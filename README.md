# Bracket on Kubernetes

## Application

## Prerequisites

## Build

Run these commands from the repository root. The build context of both images is `src/`.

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

Each service starts only when the one it depends on is healthy: database, then API, then frontend.

To stop the services and keep the data, run `docker compose down`. To delete the data as well,
run `docker compose down -v`.

## Deploy

## Verify

## Clean up

## Design decisions

## AI usage
