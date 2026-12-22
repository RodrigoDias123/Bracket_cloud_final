variable "cluster_name_prefix" {
  description = "Início do nome do cluster. O workspace é acrescentado no fim."
  type        = string
  default     = "bracket"
}

variable "kubernetes_version" {
  description = "Versão do Kubernetes que o minikube instala."
  type        = string
  default     = "v1.37.2"
}

variable "nodes" {
  description = "Número de nodes do cluster."
  type        = number
}

variable "cpus" {
  description = "Número de CPUs de cada node."
  type        = number
}

variable "memory" {
  description = "Memória de cada node, com a unidade. Por exemplo, 4096mb."
  type        = string
}