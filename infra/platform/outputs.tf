output "namespace" {
  description = "Namespace onde corre a aplicação."
  value       = kubernetes_namespace_v1.bracket.metadata[0].name
}