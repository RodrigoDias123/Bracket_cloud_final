# Os Secrets ficam fora do chart, para as passwords não passarem pelo Helm.
# Os valores vêm do <workspace>.secret.tfvars, que não vai para o Git.

# Password com que a base de dados é criada.
resource "kubernetes_secret_v1" "db" {
  metadata {
    name      = "bracket-db-secret"
    namespace = kubernetes_namespace_v1.bracket.metadata[0].name
  }

  data = {
    POSTGRES_PASSWORD = var.db_password
  }
}

# Segredos da API. O PG_DSN está aqui porque contém a password.
resource "kubernetes_secret_v1" "api" {
  metadata {
    name      = "bracket-api-secret"
    namespace = kubernetes_namespace_v1.bracket.metadata[0].name
  }

  data = {
    PG_DSN     = "postgresql://${var.db_user}:${var.db_password}@bracket-db:5432/${var.db_name}"
    JWT_SECRET = var.jwt_secret
  }
}

# Conta de administrador. Só o Job a recebe, a API não precisa dela.
resource "kubernetes_secret_v1" "admin" {
  metadata {
    name      = "bracket-admin-secret"
    namespace = kubernetes_namespace_v1.bracket.metadata[0].name
  }

  data = {
    ADMIN_EMAIL    = var.admin_email
    ADMIN_PASSWORD = var.admin_password
  }
}