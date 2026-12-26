#!/usr/bin/env bash
# Reinicia o DNS do cluster depois de o Calico estar pronto.
# Num cluster novo, o CoreDNS pode arrancar antes do Calico e ficar noutra rede,
# sem conseguir responder aos Pods da aplicação.
# É o Terraform que o chama, em infra/cluster.
#
# Uso: ./scripts/restart-dns.sh <profile>
set -euo pipefail

if [ $# -ne 1 ] || [ -z "$1" ]; then
  echo "uso: $0 <profile>" >&2
  exit 1
fi
profile="$1"

kubectl --context "$profile" -n kube-system rollout status daemonset/calico-node --timeout=300s
kubectl --context "$profile" -n kube-system rollout restart deployment/coredns
kubectl --context "$profile" -n kube-system rollout status deployment/coredns --timeout=180s