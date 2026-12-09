###############################################################################
# AISIA — Terraform AWS variables
#
# Contrat NORMALISÉ v6.14.1 : les 13 variables communes ci-dessous sont
# identiques (noms + types + defaults cloud-agnostiques) à tous les clouds ×
# substrats (référence : infra/terraform/gcp/{k8s,swarm}). Les defaults
# spécifiques au cloud (region, instance_flavor, substrate) sont adaptés à AWS.
# Substrat AWS = EKS managed (k8s).
###############################################################################

# ── Contrat normalisé (commun à tous les clouds) ───────────────────────────
variable "org_id" {
  description = "Identifiant de l'organisation AISIA (tenant)."
  type        = string
}

variable "service_key" {
  description = "Brique déployée (C1..C11, cf. aisia_deployable_services)."
  type        = string
}

variable "runtime_kind" {
  description = "edge|compute|compute-gpu|data|ops|security."
  type        = string
  default     = "compute"
}

variable "substrate" {
  description = "Substrat cible (k8s|swarm). Ici : k8s (EKS)."
  type        = string
  default     = "k8s"
}

variable "profile" {
  description = "Profil de dimensionnement (S|M|L|XL)."
  type        = string
  default     = "S"
}

variable "region" {
  description = "Région AWS (eu-west-3 = Paris pour conformité RGPD)."
  type        = string
  default     = "eu-west-3"
}

variable "node_count" {
  description = "Nombre de nœuds workers EKS (mappé depuis le profil)."
  type        = number
  default     = 1
}

variable "instance_flavor" {
  description = "Type d'instance EC2 des worker nodes EKS (ex: t3.large)."
  type        = string
  default     = "t3.large"
}

variable "image_registry" {
  description = "Registry des images AISIA."
  type        = string
  default     = "registry.aisia.fr"
}

variable "image_tag" {
  description = "Tag d'image AISIA à déployer."
  type        = string
  default     = "v6.14.50"
}

variable "domain" {
  description = "Domaine custom de l'org (vide = *.aisia.fr)."
  type        = string
  default     = ""
}

variable "tier" {
  description = "Offre (saas|baas|paas)."
  type        = string
  default     = "saas"
}

variable "gpu_enabled" {
  description = "Provisionner un pool GPU (runtime compute-gpu / inférence C4)."
  type        = bool
  default     = false
}

# ── Spécifiques AWS ────────────────────────────────────────────────────────
variable "env" {
  description = "Environnement (prod, staging, dev)."
  type        = string
  default     = "prod"
  validation {
    condition     = contains(["prod", "staging", "dev"], var.env)
    error_message = "env doit etre 'prod', 'staging' ou 'dev'."
  }
}

###############################################################################
# Networking
###############################################################################
variable "vpc_cidr" {
  description = "CIDR du VPC (RFC1918)."
  type        = string
  default     = "10.20.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDRs des 3 subnets publics (1 par AZ)."
  type        = list(string)
  default     = ["10.20.1.0/24", "10.20.2.0/24", "10.20.3.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDRs des 3 subnets prives (1 par AZ)."
  type        = list(string)
  default     = ["10.20.11.0/24", "10.20.12.0/24", "10.20.13.0/24"]
}

variable "single_nat_gateway" {
  description = "Mutualiser un seul NAT gateway (cost-saving) ou 1 par AZ (HA)."
  type        = bool
  default     = false
}

###############################################################################
# EKS
###############################################################################
variable "cluster_name" {
  description = "Nom du cluster EKS."
  type        = string
  default     = "aisia-eks"
}

variable "kubernetes_version" {
  description = "Version Kubernetes EKS."
  type        = string
  default     = "1.30"
}

variable "node_disk_size_gb" {
  description = "Taille disque EBS root des worker nodes (GiB)."
  type        = number
  default     = 100
}

variable "cluster_endpoint_public_access" {
  description = "Expose l'API Kubernetes EKS sur Internet. Faux par défaut (endpoint privé, joignable depuis le VPC, un VPN ou un bastion). Vrai exige cluster_endpoint_public_access_cidrs."
  type        = bool
  default     = false
}

variable "cluster_endpoint_public_access_cidrs" {
  description = "CIDR autorisés sur l'endpoint public EKS (IP d'administration, runner CI). Ignoré si l'endpoint public est désactivé ; 0.0.0.0/0 refusé."
  type        = list(string)
  default     = []
  validation {
    condition = alltrue([
      for c in var.cluster_endpoint_public_access_cidrs : can(cidrhost(c, 0)) && !endswith(c, "/0")
    ])
    error_message = "cluster_endpoint_public_access_cidrs : CIDR valides uniquement, jamais 0.0.0.0/0 ni ::/0."
  }
}

variable "node_security_group_enable_recommended_rules" {
  description = "Conserve les règles recommandées du module EKS amont pour le groupe de sécurité des nœuds, dont la sortie complète via NAT. Mettre false pour n'appliquer que node_security_group_additional_rules."
  type        = bool
  default     = true
}

variable "node_security_group_additional_rules" {
  description = "Règles supplémentaires du groupe de sécurité des nœuds EKS (format du module terraform-aws-modules/eks). Sert à décrire une sortie restreinte quand les règles recommandées sont désactivées."
  type        = any
  default     = {}
}

###############################################################################
# RDS Aurora PostgreSQL serverless v2
###############################################################################
variable "db_name" {
  description = "Nom de la base AISIA (ETL CrateDB compat PostgreSQL)."
  type        = string
  default     = "aisia"
}

variable "db_master_username" {
  description = "Username master Aurora (mot de passe genere automatiquement)."
  type        = string
  default     = "aisia_admin"
}

variable "db_engine_version" {
  description = "Version Aurora PostgreSQL."
  type        = string
  default     = "16.2"
}

variable "db_serverless_min_capacity" {
  description = "Capacite minimum ACU (Aurora Serverless v2)."
  type        = number
  default     = 0.5
}

variable "db_serverless_max_capacity" {
  description = "Capacite maximum ACU (Aurora Serverless v2)."
  type        = number
  default     = 8.0
}

variable "db_backup_retention_days" {
  description = "Retention backups Aurora (jours)."
  type        = number
  default     = 14
}

variable "db_kms_key_arn" {
  description = "ARN d'une clé KMS existante pour chiffrer Aurora. Null = le module crée une clé dédiée avec rotation. Changer la clé d'un cluster existant le recrée : pour un cluster déjà chiffré par aws/rds, passer l'ARN de cette clé."
  type        = string
  default     = null
}

###############################################################################
# Secrets Manager — providers API keys
###############################################################################
variable "provider_secret_names" {
  description = "Liste des noms providers a creer dans Secrets Manager."
  type        = list(string)
  default = [
    "anthropic",
    "openai",
    "mistral",
    "groq",
    "google-gemini",
    "cohere",
    "perplexity",
    "deepseek",
    "stripe",
    "ovh",
    "huggingface",
  ]
}

###############################################################################
# GPU — pools de nœuds pour les modèles à poids ouverts (v6.14.50)
###############################################################################
# Pools de nœuds GPU dédiés aux modèles à poids ouverts (AISIA v6.14.50).
# Map « nom du pool => définition » ; vide par défaut = aucun GPU, aucun coût.
# Nom du pool : minuscules/chiffres/tirets, 12 caractères maximum, commence par une lettre.
#
# Champs :
# gpu_class     Classe de GPU : l4, a10g, l40s, a100-40g, a100-80g, h100, h200, mi300x.
# gpu_count     GPUs par nœud : 1, 2, 4 ou 8 (selon le catalogue du fournisseur ;
#               une combinaison absente est refusée au plan, avec la liste des profils offerts).
#     node_count    Nombre de nœuds au démarrage (défaut 1).
#     min_nodes     Borne basse de l'autoscaling (défaut 0 = mise à l'échelle à zéro). (EKS : exige Cluster Autoscaler ou Karpenter pour agir.)
#     max_nodes     Borne haute de l'autoscaling (défaut = max(node_count, 1)).
#     model_disk_gb Taille (GiB) du disque LOCAL des modèles, monté sur /var/lib/aisia/models
#                   (disque bloc rattaché au nœud, jamais NFS/NAS ; défaut 500).
#     spot          Nœuds préemptibles (moins chers, évincables ; défaut false).
#
# Le profil matériel résultant est « <gpu_class>-x<gpu_count> » (ex. h100-x8) : c'est la valeur
# exportée dans AISIA_HARDWARE_PROFILE (sortie aisia_env).
# AWS : pas de profil 2× (G6/G5/G6e : 1, 4, 8 GPU ; P4d/P4de/P5e : 8 ; P5 : 1 ou 8) ; MI300X absent. min_nodes = 0 borne le groupe géré ; la réduction effective à zéro exige Cluster Autoscaler ou Karpenter dans le cluster.
variable "gpu_pools" {
  description = "Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids ouverts : map nom du pool vers définition (gpu_class, gpu_count, node_count, disque des modèles…). Vide = aucun GPU, aucun coût. Le profil <classe>-x<n> est exporté dans AISIA_HARDWARE_PROFILE."
  type = map(object({
    gpu_class     = string
    gpu_count     = optional(number, 1)
    node_count    = optional(number, 1)
    min_nodes     = optional(number, 0)
    max_nodes     = optional(number)
    model_disk_gb = optional(number, 500)
    spot          = optional(bool, false)
  }))
  default  = {}
  nullable = false

  validation {
    condition     = alltrue([for k, _ in var.gpu_pools : can(regex("^[a-z][a-z0-9-]{0,11}$", k))])
    error_message = "gpu_pools : nom de pool en minuscules/chiffres/tirets, 12 caractères maximum, commençant par une lettre."
  }

  validation {
    condition     = alltrue([for p in values(var.gpu_pools) : contains(["l4", "a10g", "l40s", "a100-40g", "a100-80g", "h100", "h200", "mi300x"], p.gpu_class)])
    error_message = "gpu_pools[*].gpu_class doit valoir : l4, a10g, l40s, a100-40g, a100-80g, h100, h200, mi300x."
  }

  validation {
    condition     = alltrue([for p in values(var.gpu_pools) : contains([1, 2, 4, 8], p.gpu_count)])
    error_message = "gpu_pools[*].gpu_count doit valoir 1, 2, 4 ou 8."
  }

  validation {
    condition     = alltrue([for p in values(var.gpu_pools) : p.node_count >= 0 && p.model_disk_gb >= 100])
    error_message = "gpu_pools[*] : node_count >= 0 et model_disk_gb >= 100."
  }

  validation {
    condition = alltrue([
      for p in values(var.gpu_pools) :
      p.min_nodes >= 0 && p.min_nodes <= p.node_count && p.node_count <= coalesce(p.max_nodes, max(p.node_count, 1))
    ])
    error_message = "gpu_pools[*] : min_nodes <= node_count <= max_nodes est exigé."
  }
}

variable "primary_gpu_pool" {
  description = "Pool dont le profil matériel est exporté dans AISIA_HARDWARE_PROFILE (sortie `aisia_env`). Vide = premier pool par ordre alphabétique."
  type        = string
  default     = ""
  nullable    = false
}
