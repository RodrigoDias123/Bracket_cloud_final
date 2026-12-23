# Lê os outputs do infra/cluster. O workspace é o mesmo nas duas pastas:
# em dev lê o cluster bracket-dev, em prod lê o bracket-prod.
data "terraform_remote_state" "cluster" {
  backend   = "local"
  workspace = terraform.workspace

  config = {
    path          = "${path.module}/../cluster/terraform.tfstate"
    workspace_dir = "${path.module}/../cluster/terraform.tfstate.d"
  }
}

locals {
  cluster = data.terraform_remote_state.cluster.outputs
}

# Espaço próprio para a aplicação dentro do cluster.
resource "kubernetes_namespace_v1" "bracket" {
  metadata {
    name = var.namespace
  }
}

# Porta de entrada do cluster. O chart traz também os tipos da Gateway API,
# como Gateway e HTTPRoute, que a fase 7 vai usar.
resource "helm_release" "envoy_gateway" {
  name             = "eg"
  repository       = "oci://docker.io/envoyproxy"
  chart            = "gateway-helm"
  version          = var.envoy_gateway_version
  namespace        = "envoy-gateway-system"
  create_namespace = true

  # Segundos à espera de que os Pods fiquem prontos. A primeira vez descarrega a imagem.
  timeout = 600
}