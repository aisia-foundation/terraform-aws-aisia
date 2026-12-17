###############################################################################
# terraform-aws-aisia — variables d'entrée.
# Substrat Docker Swarm sur AWS EC2. Contrat normalisé v6.9.61.
#
# Auth AWS : le consumer configure `provider "aws" { region = var.region }`
# dans son root module. Les credentials (AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY
# / profil ~/.aws/credentials) ne transitent pas par les variables du module.
###############################################################################

# ── Contrat normalisé (commun à tous les clouds × substrats) ───────────────
variable "org_id" {
  description = "Identifiant de l'organisation AISIA (tenant)."
  type        = string
}

variable "service_key" {
  description = "Brique déployée (C1..C11)."
  type        = string
}

variable "runtime_kind" {
  description = "edge | compute | compute-gpu | data | ops | security."
  type        = string
  default     = "compute"
}

variable "substrate" {
  description = "Substrat cible. Ce module provisionne le substrat 'swarm'."
  type        = string
  default     = "swarm"
}

variable "profile" {
  description = "Profil de dimensionnement (S | M | L | XL)."
  type        = string
  default     = "S"
}

variable "node_count" {
  description = "Nombre de workers Swarm (le manager est en plus)."
  type        = number
  default     = 1

  validation {
    condition     = var.node_count >= 0 && floor(var.node_count) == var.node_count
    error_message = "node_count doit être un entier positif ou nul."
  }
}

variable "instance_flavor" {
  description = "Type d'instance EC2 des nœuds Swarm (manager + workers). Ex : t3.large, m6i.xlarge."
  type        = string
  default     = "t3.large"
}

variable "image_registry" {
  description = "Registry des images AISIA."
  type        = string
  default     = "registry.aisia.fr"
}

variable "image_tag" {
  description = "Tag d'image AISIA à déployer (ex. v6.14.52)."
  type        = string
  default     = "v6.14.52"
}

variable "domain" {
  description = "Domaine custom de l'org (vide = *.aisia.fr)."
  type        = string
  default     = ""
}

variable "tier" {
  description = "Offre tarifaire AISIA (saas | baas | paas)."
  type        = string
  default     = "saas"
  validation {
    condition     = contains(["saas", "baas", "paas"], var.tier)
    error_message = "tier doit etre 'saas', 'baas' ou 'paas'."
  }
}

variable "gpu_enabled" {
  description = "Signal GPU actif. Pour GPU sur Swarm, utiliser un instance_flavor GPU (ex. g5.xlarge, p3.2xlarge)."
  type        = bool
  default     = false
}

# ── Spécifiques AWS Swarm ──────────────────────────────────────────────────
variable "region" {
  description = "Région AWS (eu-west-3 = Paris pour conformité RGPD)."
  type        = string
  default     = "eu-west-3"
}

variable "env" {
  description = "Environnement (prod | staging | dev). Utilisé pour le tagging AWS."
  type        = string
  default     = "prod"
  validation {
    condition     = contains(["prod", "staging", "dev"], var.env)
    error_message = "env doit etre 'prod', 'staging' ou 'dev'."
  }
}

variable "cluster_name" {
  description = "Nom logique du cluster Swarm (préfixe des ressources AWS)."
  type        = string
  default     = "aisia-swarm"
}

variable "vpc_cidr" {
  description = "CIDR du VPC (RFC1918)."
  type        = string
  default     = "10.40.0.0/16"
}

variable "subnet_cidr" {
  description = "CIDR du subnet public hébergeant les nœuds Swarm."
  type        = string
  default     = "10.40.1.0/24"
}

variable "availability_zone" {
  description = "AZ cible du subnet (vide = première AZ disponible de la région)."
  type        = string
  default     = ""
}

variable "node_disk_size_gb" {
  description = "Taille du disque EBS root des nœuds (GiB)."
  type        = number
  default     = 50
}

variable "ssh_public_key" {
  description = "Clé publique SSH (contenu OpenSSH). Vide = pas de key pair (accès SSM uniquement)."
  type        = string
  default     = ""
}

variable "ssh_allowed_cidr" {
  description = "CIDR optionnel autorisé pour SSH. Null désactive l'exposition SSH et impose SSM/console."
  type        = string
  default     = null
  nullable    = true
  validation {
    condition = var.ssh_allowed_cidr == null || (
      trimspace(var.ssh_allowed_cidr) != "" &&
      var.ssh_allowed_cidr != "0.0.0.0/0" &&
      can(cidrhost(var.ssh_allowed_cidr, 0))
    )
    error_message = "ssh_allowed_cidr doit être un CIDR valide et ne peut jamais être 0.0.0.0/0. Omettez-le pour désactiver SSH."
  }
}

variable "egress_cidr_blocks" {
  description = "CIDR autorisés en sortie TCP 80/443 (paquets, images, API). Le reste du trafic sortant est limité au VPC. Défaut Internet ; restreindre au CIDR d'un proxy ou d'un miroir pour durcir."
  type        = list(string)
  default     = ["0.0.0.0/0"]
  nullable    = false
  validation {
    condition     = length(var.egress_cidr_blocks) > 0 && alltrue([for c in var.egress_cidr_blocks : can(cidrhost(c, 0))])
    error_message = "egress_cidr_blocks doit contenir au moins un CIDR valide."
  }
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
#     node_count    Nombre de workers GPU (défaut 1). 0 = pool déclaré mais sans nœud
#                   (mise à l'échelle à zéro manuelle : Swarm n'a pas d'autoscaling d'instances).
#     model_disk_gb Taille (GiB) du disque LOCAL des modèles, monté sur /var/lib/aisia/models
#                   (disque bloc rattaché au nœud, jamais NFS/NAS ; défaut 500).
#
# Le profil matériel résultant est « <gpu_class>-x<gpu_count> » (ex. h100-x8) : c'est la valeur
# exportée dans AISIA_HARDWARE_PROFILE (sortie aisia_env).
# AWS : pas de profil 2× (G6/G5/G6e : 1, 4, 8 GPU ; P4d/P4de/P5e : 8 ; P5 : 1 ou 8) ; MI300X absent. Le quota « Running On-Demand G/VT » ou « P » du compte doit couvrir les vCPU.
variable "gpu_pools" {
  description = "Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids ouverts : map nom du pool vers définition (gpu_class, gpu_count, node_count, disque des modèles…). Vide = aucun GPU, aucun coût. Le profil <classe>-x<n> est exporté dans AISIA_HARDWARE_PROFILE."
  type = map(object({
    gpu_class     = string
    gpu_count     = optional(number, 1)
    node_count    = optional(number, 1)
    model_disk_gb = optional(number, 500)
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
    condition     = alltrue([for p in values(var.gpu_pools) : p.node_count >= 0 && floor(p.node_count) == p.node_count && p.model_disk_gb >= 100 && floor(p.model_disk_gb) == p.model_disk_gb])
    error_message = "gpu_pools[*] : node_count et model_disk_gb doivent être des entiers, respectivement >= 0 et >= 100."
  }
}

variable "primary_gpu_pool" {
  description = "Pool dont le profil matériel est exporté dans AISIA_HARDWARE_PROFILE (sortie `aisia_env`). Vide = premier pool par ordre alphabétique."
  type        = string
  default     = ""
  nullable    = false
}

variable "gpu_ami_ssm_parameter" {
  description = "Paramètre SSM public de l'AMI GPU AWS Deep Learning (Ubuntu 22.04, pilote NVIDIA préinstallé). Lu seulement si gpu_pools est non vide et gpu_ami_id vide. Source : https://docs.aws.amazon.com/dlami/latest/devguide/find-dlami-id.html"
  type        = string
  default     = "/aws/service/deeplearning/ami/x86_64/base-oss-nvidia-driver-ubuntu-22.04/latest/ami-id"
}

variable "gpu_ami_id" {
  description = "ID d'AMI GPU imposé (épinglage reproductible). Vide = résolu via gpu_ami_ssm_parameter."
  type        = string
  default     = ""
}
