#!/usr/bin/env bash
# Corre uma vez, quando o dev container é criado. Confirma as ferramentas.
# Para repetir: bash .devcontainer/setup.sh
set -uo pipefail

# O volume do minikube nasce com o root como dono.
if [ -n "${MINIKUBE_HOME:-}" ] && [ -d "$MINIKUBE_HOME" ]; then
  sudo chown "$(id -u):$(id -g)" "$MINIKUBE_HOME"
fi

missing=0
check() {
  local name="$1"; shift
  local out
  if out="$("$@" 2>/dev/null)" && [ -n "$out" ]; then
    printf '%-10s %s\n' "$name" "$(printf '%s\n' "$out" | head -n 1)"
  else
    printf '%-10s FALTA\n' "$name"
    missing=1
  fi
}

check docker    docker --version
check compose   docker compose version
check minikube  minikube version --short
check kubectl   kubectl version --client
check helm      helm version --short
check terraform terraform version
check trivy     trivy --version

# O minikube precisa de memória livre para o cluster.
printf '%-10s %s GB\n' "memoria" "$(awk '/MemTotal/ {printf "%.1f", $2/1024/1024}' /proc/meminfo)"

if [ "$missing" -ne 0 ]; then
  echo "Falta pelo menos uma ferramenta. Tenta: Dev Containers: Rebuild Container."
  exit 1
fi
echo "Ambiente pronto."
