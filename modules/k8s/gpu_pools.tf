###############################################################################
# terraform-aws-aisia/modules/k8s — node groups GPU (EKS).
#
# Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids
# ouverts (Ollama, vLLM) — AISIA v6.14.50. Désactivé par défaut : `gpu_pools = {}`
# ne crée aucune ressource.
#
# Catalogue : types d'instance officiels, vérifiés sur la documentation du
# fournisseur le 2026-12-04. Une classe absente chez ce fournisseur est listée dans
# le README ; aucun type non vérifié n'est proposé. Aucun prix n'est stocké ici :
# la sortie `gpu_pricing_urls` renvoie vers la page de prix officielle.
###############################################################################

locals {
  # Source : pages de familles EC2 (liens doc_url), relues le 2026-12-04.
  #   G6 (L4)        1× g6.xlarge · 4× g6.12xlarge · 8× g6.48xlarge   (pas de 2×)
  #   G5 (A10G)      1× g5.xlarge · 4× g5.12xlarge · 8× g5.48xlarge   (pas de 2×)
  #   G6e (L40S)     1× g6e.xlarge · 4× g6e.12xlarge · 8× g6e.48xlarge
  #   P4d/P4de       8× A100 40 Go (p4d.24xlarge) · 8× A100 80 Go (p4de.24xlarge)
  #   P5 (H100)      1× p5.4xlarge · 8× p5.48xlarge
  #   P5e/P5en       8× H200 (p5e.48xlarge ; p5en.48xlarge existe aussi, non retenu)
  # Absent chez AWS : MI300X (AMD).
  gpu_catalog = {
    "l4-x1" = {
      instance_type = "g6.xlarge"
      gpu_count     = 1
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://aws.amazon.com/ec2/instance-types/g6/"
      pricing_url   = "https://aws.amazon.com/ec2/pricing/on-demand/"
    }
    "l4-x4" = {
      instance_type = "g6.12xlarge"
      gpu_count     = 4
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://aws.amazon.com/ec2/instance-types/g6/"
      pricing_url   = "https://aws.amazon.com/ec2/pricing/on-demand/"
    }
    "l4-x8" = {
      instance_type = "g6.48xlarge"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://aws.amazon.com/ec2/instance-types/g6/"
      pricing_url   = "https://aws.amazon.com/ec2/pricing/on-demand/"
    }
    "a10g-x1" = {
      instance_type = "g5.xlarge"
      gpu_count     = 1
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://aws.amazon.com/ec2/instance-types/g5/"
      pricing_url   = "https://aws.amazon.com/ec2/pricing/on-demand/"
    }
    "a10g-x4" = {
      instance_type = "g5.12xlarge"
      gpu_count     = 4
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://aws.amazon.com/ec2/instance-types/g5/"
      pricing_url   = "https://aws.amazon.com/ec2/pricing/on-demand/"
    }
    "a10g-x8" = {
      instance_type = "g5.48xlarge"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 24
      requires_spot = false
      doc_url       = "https://aws.amazon.com/ec2/instance-types/g5/"
      pricing_url   = "https://aws.amazon.com/ec2/pricing/on-demand/"
    }
    "l40s-x1" = {
      instance_type = "g6e.xlarge"
      gpu_count     = 1
      vendor        = "nvidia"
      vram_gb       = 48
      requires_spot = false
      doc_url       = "https://aws.amazon.com/ec2/instance-types/g6e/"
      pricing_url   = "https://aws.amazon.com/ec2/pricing/on-demand/"
    }
    "l40s-x4" = {
      instance_type = "g6e.12xlarge"
      gpu_count     = 4
      vendor        = "nvidia"
      vram_gb       = 48
      requires_spot = false
      doc_url       = "https://aws.amazon.com/ec2/instance-types/g6e/"
      pricing_url   = "https://aws.amazon.com/ec2/pricing/on-demand/"
    }
    "l40s-x8" = {
      instance_type = "g6e.48xlarge"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 48
      requires_spot = false
      doc_url       = "https://aws.amazon.com/ec2/instance-types/g6e/"
      pricing_url   = "https://aws.amazon.com/ec2/pricing/on-demand/"
    }
    "a100-40g-x8" = {
      instance_type = "p4d.24xlarge"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 40
      requires_spot = false
      doc_url       = "https://aws.amazon.com/ec2/instance-types/p4/"
      pricing_url   = "https://aws.amazon.com/ec2/pricing/on-demand/"
    }
    "a100-80g-x8" = {
      instance_type = "p4de.24xlarge"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://aws.amazon.com/ec2/instance-types/p4/"
      pricing_url   = "https://aws.amazon.com/ec2/pricing/on-demand/"
    }
    "h100-x1" = {
      instance_type = "p5.4xlarge"
      gpu_count     = 1
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://aws.amazon.com/ec2/instance-types/p5/"
      pricing_url   = "https://aws.amazon.com/ec2/pricing/on-demand/"
    }
    "h100-x8" = {
      instance_type = "p5.48xlarge"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 80
      requires_spot = false
      doc_url       = "https://aws.amazon.com/ec2/instance-types/p5/"
      pricing_url   = "https://aws.amazon.com/ec2/pricing/on-demand/"
    }
    "h200-x8" = {
      instance_type = "p5e.48xlarge"
      gpu_count     = 8
      vendor        = "nvidia"
      vram_gb       = 141
      requires_spot = false
      doc_url       = "https://aws.amazon.com/ec2/instance-types/p5/"
      pricing_url   = "https://aws.amazon.com/ec2/pricing/on-demand/"
    }
  }
}

locals {
  gpu_pools = {
    for name, p in var.gpu_pools : name => merge(p, {
      profile       = "${p.gpu_class}-x${p.gpu_count}"
      spec          = lookup(local.gpu_catalog, "${p.gpu_class}-x${p.gpu_count}", null)
      instance_type = try(local.gpu_catalog["${p.gpu_class}-x${p.gpu_count}"].instance_type, "unsupported-${p.gpu_class}-x${p.gpu_count}")
      vendor        = try(local.gpu_catalog["${p.gpu_class}-x${p.gpu_count}"].vendor, "nvidia")
      max_nodes     = coalesce(p.max_nodes, max(p.node_count, 1))
    })
  }

  # Pool dont le profil est exporté (AISIA_HARDWARE_PROFILE).
  gpu_primary_pool = var.primary_gpu_pool != "" ? var.primary_gpu_pool : (length(local.gpu_pools) > 0 ? sort(keys(local.gpu_pools))[0] : "")

  aisia_hardware_profile = local.gpu_primary_pool != "" ? try(local.gpu_pools[local.gpu_primary_pool].profile, "") : ""

  # Profils offerts par ce fournisseur (message d'erreur lisible).
  gpu_profiles_available = join(", ", sort(keys(local.gpu_catalog)))
}

locals {
  # Labels de nœud : le placement des services Ollama et vLLM d'AISIA cible
  # `aisia_ollama_cloud` / `aisia_vllm` ; le profil est lisible par `aisia_hardware_profile`.
  gpu_node_labels = {
    for name, p in local.gpu_pools : name => {
      aisia_pool             = "gpu"
      aisia_gpu              = "yes"
      aisia_gpu_class        = p.gpu_class
      aisia_gpu_count        = tostring(p.gpu_count)
      aisia_gpu_vendor       = p.vendor
      aisia_hardware_profile = p.profile
      aisia_ollama_cloud     = "yes"
      aisia_vllm             = "yes"
    }
  }
}

# Garde : refuse au plan une classe/combinaison absente du catalogue du fournisseur,
# plutôt que de laisser le fournisseur échouer à l'apply.
resource "terraform_data" "gpu_pool_guard" {
  for_each = local.gpu_pools
  input    = each.value.profile

  lifecycle {
    precondition {
      condition     = each.value.spec != null
      error_message = "Pool ${each.key} : le profil ${each.value.profile} n'existe pas chez ce fournisseur. Profils offerts : ${local.gpu_profiles_available}."
    }

    precondition {
      condition     = !try(each.value.spec.requires_spot, false) || each.value.spot
      error_message = "Le profil ${each.value.profile} n'est proposé par le fournisseur qu'en capacité préemptible/flex : positionner spot = true sur le pool ${each.key}."
    }
  }
}

resource "terraform_data" "gpu_primary_guard" {
  count = var.primary_gpu_pool != "" ? 1 : 0
  input = var.primary_gpu_pool

  lifecycle {
    precondition {
      condition     = contains(keys(var.gpu_pools), var.primary_gpu_pool)
      error_message = "primary_gpu_pool = ${var.primary_gpu_pool} n'est pas un pool déclaré dans gpu_pools."
    }
  }
}

locals {
  # Groupes de nœuds gérés EKS (AMI AL2023 NVIDIA : pilote + runtime conteneur fournis
  # par l'AMI optimisée EKS ; le device plugin NVIDIA reste à installer dans le cluster).
  gpu_node_groups = {
    for n, p in local.gpu_pools : "gpu-${n}" => {
      name           = "${var.cluster_name}-gpu-${n}"
      ami_type       = "AL2023_x86_64_NVIDIA"
      instance_types = [p.instance_type]
      capacity_type  = p.spot ? "SPOT" : "ON_DEMAND"

      min_size     = p.min_nodes
      max_size     = p.max_nodes
      desired_size = p.node_count

      labels = local.gpu_node_labels[n]

      taints = {
        gpu = {
          key    = "nvidia.com/gpu"
          value  = "present"
          effect = "NO_SCHEDULE"
        }
      }

      # Disque racine = OS (100 Gio) + disque local des modèles (model_disk_gb).
      block_device_mappings = {
        xvda = {
          device_name = "/dev/xvda"
          ebs = {
            volume_size           = p.model_disk_gb + 100
            volume_type           = "gp3"
            encrypted             = true
            delete_on_termination = true
          }
        }
      }

      tags = merge(local.common_tags, { aisia_hardware_profile = p.profile })
    }
  }
}
