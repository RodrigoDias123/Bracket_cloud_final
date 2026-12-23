# Versões fixas do Terraform e dos providers, as mesmas do curso.
terraform {
  required_version = "~> 1.17.0"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.5"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "3.3.0"
    }
  }
}

# Os dois providers ligam-se ao cluster com os dados lidos no main.tf.
provider "kubernetes" {
  host                   = local.cluster.host
  client_certificate     = local.cluster.client_certificate
  client_key             = local.cluster.client_key
  cluster_ca_certificate = local.cluster.cluster_ca_certificate
}

provider "helm" {
  kubernetes = {
    host                   = local.cluster.host
    client_certificate     = local.cluster.client_certificate
    client_key             = local.cluster.client_key
    cluster_ca_certificate = local.cluster.cluster_ca_certificate
  }
}