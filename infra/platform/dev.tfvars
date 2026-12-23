# Ambiente dev. Os segredos ficam em dev.secret.tfvars, fora do Git.
namespace = "bracket"
# Endereço do site no browser, através do Gateway.
site_url = "http://localhost:8080"

# Base de dados.
db_storage_size = "1Gi"
db_resources = {
  requests = { cpu = "100m", memory = "128Mi" }
  limits   = { cpu = "500m", memory = "512Mi" }
}

# API.
api_replicas = 1
api_resources = {
  requests = { cpu = "100m", memory = "256Mi" }
  limits   = { cpu = "1", memory = "512Mi" }
}

# Frontend.
frontend_replicas = 1
frontend_resources = {
  requests = { cpu = "50m", memory = "32Mi" }
  limits   = { cpu = "250m", memory = "128Mi" }
}

# Conta de administrador. A password está em dev.secret.tfvars.
admin_email = "admin@example.org"