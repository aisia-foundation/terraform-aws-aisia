###############################################################################
# terraform-aws-aisia — workers GPU Swarm (EC2).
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
    })
  }

  # Pool dont le profil est exporté (AISIA_HARDWARE_PROFILE).
  gpu_primary_pool = var.primary_gpu_pool != "" ? var.primary_gpu_pool : (length(local.gpu_pools) > 0 ? sort(keys(local.gpu_pools))[0] : "")

  aisia_hardware_profile = local.gpu_primary_pool != "" ? try(local.gpu_pools[local.gpu_primary_pool].profile, "") : ""

  # Profils offerts par ce fournisseur (message d'erreur lisible).
  gpu_profiles_available = join(", ", sort(keys(local.gpu_catalog)))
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
  # Un worker par (pool, indice) : hostname stable utilisé par cloud-init et par
  # la commande `docker node update`.
  gpu_nodes = merge([
    for pn, p in local.gpu_pools : {
      for i in range(p.node_count) : "${pn}-${i + 1}" => {
        pool          = pn
        hostname      = "${local.name}-gpu-${pn}-${i + 1}"
        profile       = p.profile
        gpu_class     = p.gpu_class
        gpu_count     = p.gpu_count
        vendor        = p.vendor
        spec          = p.spec
        instance_type = p.instance_type
        disk_gb       = p.model_disk_gb + 100
        spot          = false
      }
    }
  ]...)
}

locals {
  gpu_bootstrap = {
    for k, n in local.gpu_nodes : k => templatefile("${path.module}/templates/gpu-bootstrap.sh.tftpl", {
      admin_user  = "ubuntu"
      gpu_class   = n.gpu_class
      gpu_count   = n.gpu_count
      profile     = n.profile
      model_dir   = "/var/lib/aisia/models"
      driver_step = "# AMI AWS Deep Learning (Base OSS Nvidia Driver GPU) : pilote NVIDIA préinstallé, rien à faire."
    })
  }
}

data "aws_ssm_parameter" "gpu_ami" {
  count = length(local.gpu_pools) > 0 && var.gpu_ami_id == "" ? 1 : 0
  name  = var.gpu_ami_ssm_parameter
}

locals {
  gpu_ami_id = var.gpu_ami_id != "" ? var.gpu_ami_id : (length(data.aws_ssm_parameter.gpu_ami) > 0 ? nonsensitive(data.aws_ssm_parameter.gpu_ami[0].value) : "")
}

resource "aws_instance" "gpu_worker" {
  for_each = local.gpu_nodes

  ami                         = local.gpu_ami_id
  instance_type               = each.value.instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.swarm.id]
  key_name                    = var.ssh_public_key != "" ? aws_key_pair.this[0].key_name : null
  associate_public_ip_address = true

  # Pilote NVIDIA : fourni par l'AMI officielle (DLAMI) ; toolkit + runtime Docker : cloud-init.
  user_data = <<-EOT
    #cloud-config
    hostname: ${each.value.hostname}
    manage_etc_hosts: true
    write_files:
      - path: /usr/local/bin/aisia-gpu-bootstrap.sh
        permissions: "0755"
        encoding: b64
        content: ${base64encode(local.gpu_bootstrap[each.key])}
    runcmd:
      - [ /usr/local/bin/aisia-gpu-bootstrap.sh ]
  EOT

  # IMDSv2 obligatoire ; 2 sauts pour que les conteneurs Docker y accèdent.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  # Disque racine = OS (100 Gio) + disque local des modèles (model_disk_gb).
  root_block_device {
    volume_size = each.value.disk_gb
    volume_type = "gp3"
    encrypted   = true
  }

  depends_on = [aws_instance.manager, terraform_data.gpu_pool_guard, terraform_data.gpu_primary_guard]

  tags = merge(local.common_tags, {
    Name                   = each.value.hostname
    aisia_role             = "gpu-worker"
    aisia_hardware_profile = each.value.profile
  })
}
