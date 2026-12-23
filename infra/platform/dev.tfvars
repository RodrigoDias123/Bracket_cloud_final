# Ambiente dev. Os segredos ficam em dev.secret.tfvars, fora do Git.
namespace = "bracket"

# Base de dados.
db_storage_size = "1Gi"
db_resources = {
  requests = { cpu = "100m", memory = "128Mi" }
  limits   = { cpu = "500m", memory = "512Mi" }
}

# Conta de administrador. A password está em dev.secret.tfvars.
admin_email = "admin@example.org"