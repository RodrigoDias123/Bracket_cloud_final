# Ambiente prod. Os segredos ficam em prod.secret.tfvars, fora do Git.
namespace = "bracket"
# Endereço do site no browser, através do Gateway.
site_url = "http://localhost:8080"

# Base de dados. Continua com um só Pod, mas com mais recursos e mais espaço.
db_storage_size = "2Gi"
db_resources = {
  requests = { cpu = "250m", memory = "256Mi" }
  limits   = { cpu = "1", memory = "1Gi" }
}

# API. Com 2 réplicas, se uma falhar a outra continua a responder.
api_replicas = 2
api_resources = {
  requests = { cpu = "200m", memory = "384Mi" }
  limits   = { cpu = "1500m", memory = "1Gi" }
}

# Frontend.
frontend_replicas = 2
frontend_resources = {
  requests = { cpu = "100m", memory = "64Mi" }
  limits   = { cpu = "500m", memory = "256Mi" }
}

# Conta de administrador. A password está em prod.secret.tfvars.
admin_email = "admin@example.org"