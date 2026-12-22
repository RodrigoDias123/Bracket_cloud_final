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

## Deploy

## Verify

## Clean up

## Design decisions

## AI usage
