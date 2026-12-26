# Versões fixas do Terraform e do provider, as mesmas do curso.
terraform {
  required_version = "~> 1.17.0"

  required_providers {
    minikube = {
      source  = "scott-the-programmer/minikube"
      version = "~> 0.8.0"
    }
    null = {
      source  = "hashicorp/null"
      version = "3.3.2"
    }
  }
}

provider "minikube" {
  kubernetes_version = var.kubernetes_version
}