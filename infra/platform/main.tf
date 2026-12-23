# Lê os outputs do infra/cluster. O workspace é o mesmo nas duas pastas:
# em dev lê o cluster bracket-dev, em prod lê o bracket-prod.
data "terraform_remote_state" "cluster" {
  backend   = "local"
  workspace = terraform.workspace

  config = {
    path          = "${path.module}/../cluster/terraform.tfstate"
    workspace_dir = "${path.module}/../cluster/terraform.tfstate.d"
  }
}

locals {
  cluster = data.terraform_remote_state.cluster.outputs
}

# Espaço próprio para a aplicação dentro do cluster.
resource "kubernetes_namespace_v1" "bracket" {
  metadata {
    name = var.namespace
  }
}

# Porta de entrada do cluster. O chart traz também os tipos da Gateway API,
# como Gateway e HTTPRoute, que a fase 7 vai usar.
resource "helm_release" "envoy_gateway" {
  name             = "eg"
  repository       = "oci://docker.io/envoyproxy"
  chart            = "gateway-helm"
  version          = var.envoy_gateway_version
  namespace        = "envoy-gateway-system"
  create_namespace = true

  # Segundos à espera de que os Pods fiquem prontos. A primeira vez descarrega a imagem.
  timeout = 600
}

locals {
  repo_root = abspath("${path.module}/../..")

  # Cada imagem e a pasta de src/ de onde vem o seu código.
  images = {
    api      = "backend"
    frontend = "frontend"
  }

  # Resumo do conteúdo: muda quando muda o código, o Dockerfile ou o .dockerignore.
  image_hashes = {
    for name, folder in local.images : name => sha1(join("", concat(
      [
        filesha1("${local.repo_root}/${name}/Dockerfile"),
        filesha1("${local.repo_root}/src/.dockerignore"),
      ],
      [
        for f in fileset("${local.repo_root}/src/${folder}", "**") :
        "${f}:${filesha1("${local.repo_root}/src/${folder}/${f}")}"
      ],
    )))
  }

  # Por exemplo, bracket-api:3f2a9c1b7d4e. Os Pods vão usar estes nomes.
  image_names = {
    for name, hash in local.image_hashes : name => "bracket-${name}:${substr(hash, 0, 12)}"
  }
}

# Constrói as duas imagens. O contexto é src/ e o Dockerfile está fora dele.
resource "docker_image" "bracket" {
  for_each = local.image_names

  name = each.value

  build {
    context    = "${local.repo_root}/src"
    dockerfile = "${local.repo_root}/${each.key}/Dockerfile"
  }

  # Obriga a construir de novo quando o conteúdo muda.
  triggers = {
    content = local.image_hashes[each.key]
  }
}

# O minikube não vê as imagens do Docker local, por isso é preciso copiá-las.
resource "null_resource" "load_image" {
  for_each = docker_image.bracket

  triggers = {
    image_id = each.value.image_id
    cluster  = local.cluster.cluster_name
  }

  provisioner "local-exec" {
    working_dir = local.repo_root
    command     = "./scripts/load-image.sh ${local.cluster.cluster_name} ${each.value.name}"
  }
}

# A aplicação, instalada com o nosso chart.
resource "helm_release" "bracket" {
  name      = "bracket"
  chart     = "${local.repo_root}/chart"
  namespace = kubernetes_namespace_v1.bracket.metadata[0].name
  timeout   = 600

  # Só termina quando o Job que prepara a base de dados também acabar.
  wait_for_jobs = true

  values = [yamlencode({
    # O Terraform não repara em mudanças nos ficheiros de um chart local.
    # Este resumo muda com eles e obriga a atualizar. O chart não o usa.
    chartHash = sha1(join("", [
      for f in fileset("${local.repo_root}/chart", "**") : filesha1("${local.repo_root}/chart/${f}")
    ]))

    database = {
      name      = var.db_name
      user      = var.db_user
      storage   = { size = var.db_storage_size }
      resources = var.db_resources
    }

    siteUrl = var.site_url
    api = {
      image     = docker_image.bracket["api"].name
      replicas  = var.api_replicas
      resources = var.api_resources
    }
    frontend = {
      image     = docker_image.bracket["frontend"].name
      replicas  = var.frontend_replicas
      resources = var.frontend_resources
    }
  })]

  # As imagens, os tipos da Gateway API e os Secrets têm de existir antes da aplicação.
  depends_on = [
    null_resource.load_image,
    helm_release.envoy_gateway,
    kubernetes_secret_v1.db,
    kubernetes_secret_v1.api,
    kubernetes_secret_v1.admin,
  ]
}