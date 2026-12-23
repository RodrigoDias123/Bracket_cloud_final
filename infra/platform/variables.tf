variable "namespace" {
  description = "Namespace onde corre a aplicação."
  type        = string
}

variable "envoy_gateway_version" {
  description = "Versão do chart do Envoy Gateway."
  type        = string
  default     = "v1.9.3"
}

# Segredos: sem default, para o Terraform nunca usar um valor escrito no Git.
variable "db_password" {
  description = "Password da base de dados. Só letras e números, porque entra num URL."
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[A-Za-z0-9]+$", var.db_password))
    error_message = "A db_password só pode ter letras e números e não pode estar vazia."
  }
}

variable "jwt_secret" {
  description = "Chave que assina os logins."
  type        = string
  sensitive   = true
}

variable "admin_password" {
  description = "Password da conta de administrador criada no primeiro arranque."
  type        = string
  sensitive   = true

}

variable "db_storage_size" {
  description = "Tamanho do volume da base de dados. Por exemplo, 1Gi."
  type        = string
}

variable "db_resources" {
  description = "CPU e memória reservadas (requests) e máximas (limits) da base de dados."
  type = object({
    requests = object({ cpu = string, memory = string })
    limits   = object({ cpu = string, memory = string })
  })
}

variable "db_name" {
  description = "Nome da base de dados."
  type        = string
  default     = "bracket"
}

variable "db_user" {
  description = "Utilizador da base de dados."
  type        = string
  default     = "bracket"
}

variable "admin_email" {
  description = "Email da conta de administrador criada no primeiro arranque."
  type        = string
}

variable "site_url" {
  description = "Endereço que o browser usa para abrir o site, sem barra no fim."
  type        = string
}

variable "api_replicas" {
  description = "Número de Pods da API."
  type        = number
}

variable "api_resources" {
  description = "CPU e memória reservadas (requests) e máximas (limits) de cada Pod da API."
  type = object({
    requests = object({ cpu = string, memory = string })
    limits   = object({ cpu = string, memory = string })
  })
}

variable "frontend_replicas" {
  description = "Número de Pods do frontend."
  type        = number
}

variable "frontend_resources" {
  description = "CPU e memória reservadas (requests) e máximas (limits) de cada Pod do frontend."
  type = object({
    requests = object({ cpu = string, memory = string })
    limits   = object({ cpu = string, memory = string })
  })
}