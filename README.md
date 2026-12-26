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

Terraform does the whole deployment. It runs in two steps: `infra/cluster` creates the minikube
cluster, then `infra/platform` installs Envoy Gateway, builds and loads the images and installs the
application with the chart in `chart/`.

- Run one environment at a time, and destroy it before you create the other one (see [Clean up](#clean-up)).
- Run one block at a time, in order and in the same terminal. The first block starts in the repository
  root, and each one continues in the folder where the previous one ended.
- `terraform apply` shows the plan and waits. Type `yes`, and wait for `Apply complete!` before you
  paste the next block.

The passwords go in `dev.secret.tfvars` and `prod.secret.tfvars`, which Git ignores. The first step
creates each file from its `.example` and replaces every `change-me` with a random value. Do it only
before the first deployment of an environment: PostgreSQL keeps the password it was created with.
The `.env` file is only for Docker Compose and is explained in [Run locally](#run-locally).

### dev

**1. Create the secrets file:**

```bash
cd infra/platform
cp dev.secret.tfvars.example dev.secret.tfvars
for name in db_password jwt_secret admin_password; do
  sed -i "s/^$name .*/$name = \"$(openssl rand -hex 32)\"/" dev.secret.tfvars
done
cd ../..
```

**2. Create the cluster.** The plan must show `2 to add`:

```bash
cd infra/cluster
terraform init
terraform workspace select -or-create dev
terraform apply -var-file=dev.tfvars
```

**3. Deploy the platform and the application.** The plan must show `10 to add`:

```bash
cd ../platform
terraform init
terraform workspace select -or-create dev
terraform apply -var-file=dev.tfvars -var-file=dev.secret.tfvars
```

**4. Go back to the repository root:**

```bash
cd ../..
```

### prod

Destroy `dev` first. The commands are the same, with the `prod` files.

**1. Create the secrets file:**

```bash
cd infra/platform
cp prod.secret.tfvars.example prod.secret.tfvars
for name in db_password jwt_secret admin_password; do
  sed -i "s/^$name .*/$name = \"$(openssl rand -hex 32)\"/" prod.secret.tfvars
done
cd ../..
```

**2. Create the cluster.** The plan must show `2 to add`:

```bash
cd infra/cluster
terraform init
terraform workspace select -or-create prod
terraform apply -var-file=prod.tfvars
```

**3. Deploy the platform and the application.** The plan must show `10 to add`:

```bash
cd ../platform
terraform init
terraform workspace select -or-create prod
terraform apply -var-file=prod.tfvars -var-file=prod.secret.tfvars
```

**4. Go back to the repository root:**

```bash
cd ../..
```

## Verify

The steps are the same in both environments.

**1. Open the Gateway.** Keep this command running in its own terminal:

```bash
kubectl port-forward -n envoy-gateway-system svc/envoy-bracket-bracket-f74d6fb2 8080:80
```

**2. Check the Pods and the API** in another terminal. The health path is `/api/ping`, because the
Gateway sends only `/api` to the API:

```bash
kubectl get all -n bracket
curl http://localhost:8080/api/ping
```

**3. Use the application.** Open http://localhost:8080, register a user and log in. Create a club, a
tournament in that club and a player in the tournament. The sign-up page always shows "Account creation
is disabled": this text is fixed in the upstream code. Tick "I am human" and the registration works.

**4. Delete the database Pod.** The StatefulSet creates it again with the same volume:

```bash
kubectl delete pod -n bracket bracket-db-0
kubectl rollout status statefulset/bracket-db -n bracket --timeout=180s
```

**5. Log in again.** The club, the tournament and the player are still there.

### Evidence in dev

Collected on 2026-12-26.

All the objects of the namespace, and the API answering through the Gateway:

```console
$ kubectl get all -n bracket
NAME                                    READY   STATUS      RESTARTS        AGE
pod/bracket-api-5b4446fbc-g2mb8         1/1     Running     0               9m27s
pod/bracket-db-0                        1/1     Running     0               9m27s
pod/bracket-frontend-575cb54fb5-2mhzg   1/1     Running     0               9m27s
pod/bracket-setup-809a6e375a40-krjcc    0/1     Completed   2 (8m58s ago)   9m27s

NAME                       TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)    AGE
service/bracket-api        ClusterIP   10.111.172.66    <none>        8400/TCP   9m27s
service/bracket-db         ClusterIP   None             <none>        5432/TCP   9m27s
service/bracket-frontend   ClusterIP   10.109.242.223   <none>        8080/TCP   9m27s

NAME                               READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/bracket-api        1/1     1            1           9m27s
deployment.apps/bracket-frontend   1/1     1            1           9m27s

NAME                                          DESIRED   CURRENT   READY   AGE
replicaset.apps/bracket-api-5b4446fbc         1         1         1       9m27s
replicaset.apps/bracket-frontend-575cb54fb5   1         1         1       9m27s

NAME                          READY   AGE
statefulset.apps/bracket-db   1/1     9m27s

NAME                                   STATUS     COMPLETIONS   DURATION   AGE
job.batch/bracket-setup-809a6e375a40   Complete   1/1           53s        9m27s

$ curl http://localhost:8080/api/ping
"ping"
```

The tournament and its player, created through the Gateway:

![Player list of the dev tournament](docs/images/dev-player.png)

The database Pod is deleted. The UID shows that the Pod is a new one, and the data is still there:

```console
$ kubectl get pod bracket-db-0 -n bracket -o jsonpath='{.metadata.uid}{"\n"}'
ae7a3ff6-16e7-4713-b4ba-3178b9453d3a

$ kubectl exec -n bracket bracket-db-0 -- psql -U bracket -d bracket -c "select name from clubs" -c "select name from tournaments" -c "select name from players"
   name   
----------
 Club DEV
(1 row)

    name     
-------------
 Torneio DEV
(1 row)

    name     
-------------
 jogador DEV
(1 row)

$ kubectl delete pod -n bracket bracket-db-0
pod "bracket-db-0" deleted from bracket namespace

$ kubectl rollout status statefulset/bracket-db -n bracket --timeout=180s
Waiting for 1 pods to be ready...
partitioned roll out complete: 1 new pods have been updated...

$ kubectl get pod,pvc -n bracket
NAME                                    READY   STATUS      RESTARTS        AGE
pod/bracket-api-5b4446fbc-g2mb8         1/1     Running     0               10m
pod/bracket-db-0                        1/1     Running     0               6s
pod/bracket-frontend-575cb54fb5-2mhzg   1/1     Running     0               10m
pod/bracket-setup-809a6e375a40-krjcc    0/1     Completed   2 (9m37s ago)   10m

NAME                                      STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
persistentvolumeclaim/data-bracket-db-0   Bound    pvc-b5070d8d-9084-4d5f-924c-88d9b142a124   1Gi        RWO            local-path     <unset>                 10m

$ kubectl get pod bracket-db-0 -n bracket -o jsonpath='{.metadata.uid}{"\n"}'
b551d191-6f16-4c10-a2b4-cfee4a506e7e

$ kubectl exec -n bracket bracket-db-0 -- psql -U bracket -d bracket -c "select name from clubs" -c "select name from tournaments" -c "select name from players"
   name   
----------
 Club DEV
(1 row)

    name     
-------------
 Torneio DEV
(1 row)

    name     
-------------
 jogador DEV
(1 row)
```

The club after a new log in:

![Club list in dev after the database Pod was deleted](docs/images/dev-club-after.png)

### Evidence in prod

Collected on 2026-12-26. The API and the frontend have two replicas each.

All the objects of the namespace, and the API answering through the Gateway:

```console
$ kubectl get all -n bracket
NAME                                    READY   STATUS      RESTARTS        AGE
pod/bracket-api-756bfff895-7kc2s        1/1     Running     0               5m12s
pod/bracket-api-756bfff895-btctp        1/1     Running     0               5m12s
pod/bracket-db-0                        1/1     Running     0               5m12s
pod/bracket-frontend-7d5686c76d-ngg5m   1/1     Running     0               5m12s
pod/bracket-frontend-7d5686c76d-r7ngl   1/1     Running     0               5m12s
pod/bracket-setup-809a6e375a40-ct6s8    0/1     Completed   2 (4m42s ago)   5m12s

NAME                       TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)    AGE
service/bracket-api        ClusterIP   10.99.77.234    <none>        8400/TCP   5m12s
service/bracket-db         ClusterIP   None            <none>        5432/TCP   5m12s
service/bracket-frontend   ClusterIP   10.99.170.100   <none>        8080/TCP   5m12s

NAME                               READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/bracket-api        2/2     2            2           5m12s
deployment.apps/bracket-frontend   2/2     2            2           5m12s

NAME                                          DESIRED   CURRENT   READY   AGE
replicaset.apps/bracket-api-756bfff895        2         2         2       5m12s
replicaset.apps/bracket-frontend-7d5686c76d   2         2         2       5m12s

NAME                          READY   AGE
statefulset.apps/bracket-db   1/1     5m12s

NAME                                   STATUS     COMPLETIONS   DURATION   AGE
job.batch/bracket-setup-809a6e375a40   Complete   1/1           52s        5m12s

$ curl http://localhost:8080/api/ping
"ping"
```

The club, and the player in its tournament, created through the Gateway:

![Club list in prod](docs/images/prod-club.png)

![Player list of the prod tournament](docs/images/prod-player.png)

The database Pod is deleted. The UID changes and the data stays:

```console
$ kubectl get pod bracket-db-0 -n bracket -o jsonpath='{.metadata.uid}{"\n"}'
f5ccb761-b2bc-41e6-96de-ee54d437ac62

$ kubectl exec -n bracket bracket-db-0 -- psql -U bracket -d bracket -c "select name from clubs" -c "select name from tournaments" -c "select name from players"
 name 
------
 PROD
(1 row)

 name 
------
 PROD
(1 row)

 name 
------
 PROD
(1 row)

$ kubectl delete pod -n bracket bracket-db-0
pod "bracket-db-0" deleted from bracket namespace

$ kubectl rollout status statefulset/bracket-db -n bracket --timeout=180s
Waiting for 1 pods to be ready...
partitioned roll out complete: 1 new pods have been updated...

$ kubectl get pod,pvc -n bracket
NAME                                    READY   STATUS      RESTARTS        AGE
pod/bracket-api-756bfff895-7kc2s        1/1     Running     0               5m54s
pod/bracket-api-756bfff895-btctp        1/1     Running     0               5m54s
pod/bracket-db-0                        1/1     Running     0               6s
pod/bracket-frontend-7d5686c76d-ngg5m   1/1     Running     0               5m54s
pod/bracket-frontend-7d5686c76d-r7ngl   1/1     Running     0               5m54s
pod/bracket-setup-809a6e375a40-ct6s8    0/1     Completed   2 (5m24s ago)   5m54s

NAME                                      STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
persistentvolumeclaim/data-bracket-db-0   Bound    pvc-b335e902-5e81-43aa-8319-95f7e59bdb8f   2Gi        RWO            local-path     <unset>                 5m54s

$ kubectl get pod bracket-db-0 -n bracket -o jsonpath='{.metadata.uid}{"\n"}'
fdcb9387-21de-497d-865c-4011f1c4cfd9

$ kubectl exec -n bracket bracket-db-0 -- psql -U bracket -d bracket -c "select name from clubs" -c "select name from tournaments" -c "select name from players"
 name 
------
 PROD
(1 row)

 name 
------
 PROD
(1 row)

 name 
------
 PROD
(1 row)
```

After this, logging out and in again worked, and the club, the tournament and the player were still there.

## Clean up

Stop the port-forward with `Ctrl + C`. Destroy `infra/platform` first and `infra/cluster` after it:
without the cluster, Terraform cannot remove what is inside it. This deletes the database.

Start in the repository root and run one block at a time, in order. Wait for `Destroy complete!` after
each `destroy`.

For `dev`:

```bash
cd infra/platform
terraform workspace select dev
terraform destroy -var-file=dev.tfvars -var-file=dev.secret.tfvars
```

```bash
cd ../cluster
terraform workspace select dev
terraform destroy -var-file=dev.tfvars
```

```bash
cd ../..
```

For `prod`:

```bash
cd infra/platform
terraform workspace select prod
terraform destroy -var-file=prod.tfvars -var-file=prod.secret.tfvars
```

```bash
cd ../cluster
terraform workspace select prod
terraform destroy -var-file=prod.tfvars
```

```bash
cd ../..
```

Then check that no cluster is left. After `prod` was destroyed, the output started with:

```console
$ minikube profile list
* Exiting due to MK_USAGE_NO_PROFILE: No minikube profile was found.
```

## Design decisions

### Kubernetes objects

| Object | Why |
|---|---|
| **StatefulSet** for the database | The database keeps data on disk, so its Pod is not interchangeable. The StatefulSet gives it a fixed name, `bracket-db-0`, and its own volume from `volumeClaimTemplates`. A new Pod gets the same volume back. It has one replica, because two would be two separate databases. |
| **Headless Service** for the database | There is only one Pod, so no load balancing is needed. The name `bracket-db` leads directly to it. |
| **Deployments** for the API and the frontend | Their Pods are all the same and store no important data, so they can be replaced and scaled freely. |
| **Services** | Pod addresses change. A Service gives a fixed name and spreads the requests over the replicas. |
| **Job** for the migrations | With the upstream default, every API replica creates the tables when it starts, and two replicas starting together conflict. The Job does it once. An init container in each API Pod waits until the migrations are complete. The image tag is in the name of the Job, so a new API version runs a new Job. |
| **GatewayClass, Gateway and HTTPRoutes** | They are the only entrance to the application. `/api` goes to the API and everything else to the frontend. |
| **EnvoyProxy** | It makes the Service of the proxy a `ClusterIP`. The default, `LoadBalancer`, waits for an external address that minikube does not give. |

### Probes

- **Startup**, on the API and the database: gives them time to start, up to 60 and 150 seconds. Without
  it, the liveness probe could restart a container that is still starting. nginx starts in less than a
  second and does not need one.
- **Readiness**: a Pod that fails stops receiving requests, but is not restarted.
- **Liveness**: a container that fails several times in a row is restarted.

The API is checked at `/api/ping`, which does not query the database. A short database failure therefore
does not restart the API. The frontend is checked at `/healthz`, and the database with `pg_isready`.

### Requests and limits

The request is what Kubernetes reserves for a Pod and uses to choose a node. The limit is the maximum:
above the CPU limit the container is slowed down, above the memory limit it is killed. The limits stop one
component from taking all the resources of the node.

### Security

- The API, the frontend and the database run as non-root users with numeric UIDs, so that Kubernetes can
  check `runAsNonRoot`. Privilege escalation is off and all Linux capabilities are dropped.
- The Pods do not receive a Kubernetes API token, because the application never uses it.

### NetworkPolicies

Without policies, any Pod in the cluster can reach the database. All incoming traffic in the namespace is
denied, and only these paths are open:

| From | To | Port |
|---|---|---|
| Envoy proxy | frontend | 8080 |
| Envoy proxy | API | 8400 |
| API and setup Job | database | 5432 |

Outgoing traffic is not restricted, so DNS keeps working. The policies need Calico: without it, Kubernetes
accepts them but does not enforce them.

### Secrets and configuration

The rule is: if showing the value would do harm, it is a Secret.

| ConfigMap | Secret |
|---|---|
| `ENVIRONMENT`, `API_PREFIX`, `AUTO_RUN_MIGRATIONS`, `CORS_ORIGINS` | `JWT_SECRET` |
| `POSTGRES_USER`, `POSTGRES_DB` | `POSTGRES_PASSWORD` |
| | `PG_DSN`, because the password is part of the address |
| | `ADMIN_EMAIL` and `ADMIN_PASSWORD`, given only to the setup Job |

- Terraform creates the Secrets outside the chart, so that the passwords are not stored in the Helm release.
- The Terraform state does contain them in plain text. This is why the state is never committed.
- Changing a ConfigMap value of the API restarts its Pods, through a checksum annotation. Changing a
  Secret does not: the Pods must be restarted.

### Terraform and the chart

- **Two configurations.** A provider cannot connect to a cluster that is created in the same apply.
  `infra/platform` reads the connection details from the state of `infra/cluster`.
- **Our own Helm chart.** One `helm_release` installs the whole application. Terraform does not need to
  know the Gateway API types when it plans, so one apply is enough. `_helpers.tpl` and `.helmignore` come
  from `helm create`, reduced to what is used. The other templates were written for this project.
- **Image tags from the content.** The tag is a hash of the source code, the Dockerfile and
  `.dockerignore`. When one of them changes, the tag changes and Kubernetes starts new Pods.
- **CoreDNS restart.** In a new cluster, CoreDNS can start before Calico is ready and stay on another
  network. The Pods then get no DNS answers and the deployment gets stuck. `infra/cluster` waits for
  Calico and restarts CoreDNS once, with `scripts/restart-dns.sh`.
- **StorageClass.** `default-storageclass` is off, and the database asks for `local-path` by name. minikube
  enables that addon by itself in a new cluster, so a second `terraform plan` in `infra/cluster` shows
  `1 to change`: Terraform turning it off. The application is not affected.

### Application

- **One address for the site and the API.** Both have routes with the same names, such as `/clubs`, and the
  `/api` prefix separates them. The API address is fixed in the JavaScript at build time. As it is only
  `/api`, without a host, the same image works in `dev` and `prod`.
- **Logos are not kept.** The API saves uploaded logos on the disk of its own Pod. They are lost when the Pod
  is replaced, and with two replicas a logo can be missing in one of them. The brief says they are optional.
- **hCaptcha test key.** The frontend is built with the public test key that Bracket uses in development.
  Without it, the captcha does not appear and the API refuses new users. It gives no protection against
  bots, so a public installation would need its own keys.

### Differences between dev and prod

| | `dev` | `prod` |
|---|---|---|
| Cluster | 2 CPUs, 4 GB | 4 CPUs, 8 GB |
| API and frontend replicas | 1 | 2 |
| API requests / limits | 100m, 256Mi / 1 CPU, 512Mi | 200m, 384Mi / 1500m, 1Gi |
| Frontend requests / limits | 50m, 32Mi / 250m, 128Mi | 100m, 64Mi / 500m, 256Mi |
| Database requests / limits | 100m, 128Mi / 500m, 512Mi | 250m, 256Mi / 1 CPU, 1Gi |
| Database volume | 1Gi | 2Gi |

`prod` has two replicas so that the application keeps answering when one Pod fails, and more resources
because more use is expected. Each environment has its own secrets, cluster and state.

### Changes to the upstream code

The code of Bracket was not changed. The only file added to `src/` is `src/.dockerignore`, which both
images share.

One detail in `api/Dockerfile` comes from the upstream code: the API imports `tests/integration_tests/mocks.py`
when it starts, so the image includes that file.

## AI usage

I used Claude Code (Anthropic) during the whole project.

- It wrote most of the first versions of the files: the Dockerfiles, `compose.yaml`, the Terraform
  configurations, the scripts, the Helm chart and this README. I asked for comments in the code, so that
  other developers can understand it.
- It planned the work as a list of small tasks, each one with a command to verify it.
- It explained the commands and the Kubernetes objects to me, and checked the output of my commands.
- It wrote the explanations in "Design decisions", based on the choices made during the project.
- It ran some checks itself: read-only `kubectl` and `terraform` commands, image builds, and tests of the
  Compose setup and of the README commands.
- It helped to find errors. When I created `dev` from scratch, the deployment got stuck. The AI found that
  CoreDNS had started before Calico and proposed `scripts/restart-dns.sh`. I added it, and creating both
  environments from scratch then worked.

What I changed or decided:

- The Kubernetes Secrets are created by Terraform outside the chart, and not passed to the chart as values.
- All the work is committed directly to `main`, without squashing, to keep the full history.