#!/usr/bin/env bash
# Carrega uma imagem do Docker local para dentro de um cluster minikube.
# É o Terraform que o chama, em infra/platform.
#
# Uso: ./scripts/load-image.sh <profile> <image>
set -euo pipefail

if [ $# -ne 2 ] || [ -z "$1" ] || [ -z "$2" ]; then
  echo "uso: $0 <profile> <image>" >&2
  exit 1
fi
profile="$1"
image="$2"

if ! docker image inspect "$image" >/dev/null 2>&1; then
  echo "erro: a imagem $image não existe no Docker local" >&2
  exit 1
fi

echo "a carregar $image em $profile"
minikube -p "$profile" image load "$image"

# Confirma que a imagem chegou mesmo ao cluster.
loaded="$(minikube -p "$profile" image ls)"
if ! grep -qE "(^|/)${image}$" <<<"$loaded"; then
  echo "erro: $image não aparece no cluster $profile" >&2
  exit 1
fi