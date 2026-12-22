# Cria só o cluster. O que corre lá dentro fica em infra/platform.
resource "minikube_cluster" "this" {
  # Um cluster por ambiente: bracket-dev e bracket-prod.
  cluster_name = "${var.cluster_name_prefix}-${terraform.workspace}"
  driver       = "docker"

  nodes  = var.nodes
  cpus   = tostring(var.cpus)
  memory = var.memory

  # Sem o Calico, as NetworkPolicies são aceites mas não fazem nada.
  cni = "calico"
  
  # O rancher cria os volumes da base de dados. O storage-provisioner é ligado
  # pelo próprio minikube. O default-storageclass fica de fora de propósito,
  # para não haver duas StorageClasses por omissão.
  addons = ["storage-provisioner", "storage-provisioner-rancher"]
}