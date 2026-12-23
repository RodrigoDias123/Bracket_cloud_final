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