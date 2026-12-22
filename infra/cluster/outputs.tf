# O infra/platform lê estes valores para se ligar ao cluster.
output "cluster_name" {
  description = "Nome do cluster, que é também o perfil do minikube."
  value       = minikube_cluster.this.cluster_name
}

output "host" {
  description = "Endereço da API do Kubernetes."
  value       = minikube_cluster.this.host
}

output "client_certificate" {
  description = "Certificado do cliente."
  value       = minikube_cluster.this.client_certificate
  sensitive   = true
}

output "client_key" {
  description = "Chave privada do cliente."
  value       = minikube_cluster.this.client_key
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "Certificado da autoridade que assina os do cluster."
  value       = minikube_cluster.this.cluster_ca_certificate
  sensitive   = true
}