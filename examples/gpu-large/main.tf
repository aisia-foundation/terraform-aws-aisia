###############################################################################
# Exemple GPU « large » — terraform-aws-aisia (substrat Docker Swarm sur EC2)
#
# Prérequis : credentials AWS via env vars ou ~/.aws/credentials.
#   export AWS_ACCESS_KEY_ID=...
#   export AWS_SECRET_ACCESS_KEY=...
#   export AWS_DEFAULT_REGION=eu-west-3
###############################################################################

terraform {
  required_version = ">= 1.7"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "eu-west-3"
}

###############################################################################
# Substrat Swarm — 1 manager + 2 workers EC2
###############################################################################
module "aisia_aws_swarm" {
  # source  = "aisia-foundation/aisia/aws"
  # version = "6.14.50"
  source = "../../"

  org_id      = "acme"
  service_key = "C1"
  image_tag   = "v6.14.50"
  tier        = "saas"

  region          = "eu-west-3"
  node_count      = 2
  instance_flavor = "t3.large"

  # SSH est désactivé par défaut ; fournir un CIDR d'administration explicite
  # uniquement si l'accès SSM/console n'est pas disponible.
  ssh_allowed_cidr = null
  # ssh_public_key = file("~/.ssh/id_rsa.pub")
  # GPU optionnel (AISIA v6.14.50) : 8× H100 (p5.48xlarge).
  # gpu_pools = {} (défaut) ne crée aucun GPU.
  gpu_pools = {
    local-models = {
      gpu_class     = "h100"
      gpu_count     = 8
      node_count    = 1
      model_disk_gb = 4000 # 8 GPU : modèles de plusieurs centaines de Go
    }
  }
}

output "manager_ip" {
  value = module.aisia_aws_swarm.manager_ip
}

output "worker_ips" {
  value = module.aisia_aws_swarm.worker_ips
}

output "next_steps" {
  value = module.aisia_aws_swarm.next_steps
}

###############################################################################
# L2 GPU (dans votre root module après cet exemple) : profil matériel et
# placement Ollama/vLLM. `aisia_env` transmet AISIA_HARDWARE_PROFILE par extra_env ;
# OLLAMA_CLOUD_HOST, VLLM_CLOUD_URL et VLLM_CLOUD_MODEL sont posés par le module
# d'application (sorties ollama_cloud_url / vllm_cloud_url) quand l'image est renseignée.
#
# module "aisia_app" {
#   source    = "aisia-foundation/swarm/aisia"
#   extra_env = module.aisia_aws_swarm.aisia_env
#   ollama_cloud_image         = "<image Ollama officielle, tag épinglé>"
#   vllm_cloud_image           = "<image vLLM officielle, tag épinglé>"
#   vllm_cloud_model           = "<modèle à poids ouverts>"
#   vllm_cloud_tensor_parallel = 8
# }
###############################################################################

output "aisia_env" {
  description = "À passer à la stack AISIA via extra_env : AISIA_HARDWARE_PROFILE."
  value       = module.aisia_aws_swarm.aisia_env
}

output "gpu_pricing_urls" {
  description = "Pages de prix officielles du fournisseur (aucun montant dans le module)."
  value       = module.aisia_aws_swarm.gpu_pricing_urls
}

output "gpu_swarm_label_commands" {
  description = "À lancer sur un manager Swarm après le join des workers GPU."
  value       = module.aisia_aws_swarm.gpu_swarm_label_commands
}
