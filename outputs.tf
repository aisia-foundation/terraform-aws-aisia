###############################################################################
# terraform-aws-aisia — outputs (contrat normalisé substrat Swarm).
###############################################################################

output "region" {
  description = "Région AWS du déploiement."
  value       = var.region
}

output "node_count" {
  description = "Nombre de workers provisionnés (hors manager)."
  value       = var.node_count
}

output "manager_ip" {
  description = "IP publique du manager Swarm."
  value       = aws_instance.manager.public_ip
}

output "manager_private_ip" {
  description = "IP privée du manager (advertise-addr Swarm + cible des join)."
  value       = aws_instance.manager.private_ip
}

output "worker_ips" {
  description = "IPs publiques des workers Swarm."
  value       = [for w in aws_instance.worker : w.public_ip]
}

output "vpc_id" {
  description = "ID du VPC AISIA Swarm."
  value       = aws_vpc.this.id
}

output "subnet_id" {
  description = "ID du subnet public hébergeant les nœuds."
  value       = aws_subnet.public.id
}

output "security_group_id" {
  description = "ID du Security Group Swarm."
  value       = aws_security_group.swarm.id
}

output "swarm_join_token_path" {
  description = <<-EOT
    Chemin du token worker sur le manager (récupérer après apply) :
      ssh ubuntu@<manager_ip> 'sudo cat /tmp/worker-token'
  EOT
  value       = "/tmp/worker-token"
}

output "swarm_join_command" {
  description = "Gabarit de commande join (le token réel est sur le manager)."
  value       = "docker swarm join --token <WORKER_TOKEN> ${aws_instance.manager.private_ip}:2377"
}

output "endpoints" {
  description = "Endpoints applicatifs exposés par le manager (Traefik HTTP/HTTPS)."
  value = {
    http  = "http://${aws_instance.manager.public_ip}/"
    https = "https://${aws_instance.manager.public_ip}/"
    api   = "https://${aws_instance.manager.public_ip}/v1/"
  }
}

output "next_steps" {
  description = "Étapes post-apply : join workers + déploiement stack AISIA."
  value       = <<-EOT
    1. Récupérer le token worker :
       ssh ubuntu@${aws_instance.manager.public_ip} 'sudo cat /tmp/worker-token'

    2. Joindre chaque worker :
       ssh ubuntu@<worker_ip> \
         "docker swarm join --token <TOKEN> ${aws_instance.manager.private_ip}:2377"

    3. Déployer la stack AISIA (image_tag=${var.image_tag}) :
       docker stack deploy -c stack-aisia.yml aisia
  EOT
}

###############################################################################
# GPU — profil matériel, liens de prix officiels (aucun montant dans ce module)
###############################################################################
output "aisia_hardware_profile" {
  description = "Profil matériel AISIA du pool principal (ex. h100-x8), vide sans pool GPU. Valeur de AISIA_HARDWARE_PROFILE."
  value       = local.aisia_hardware_profile
}

output "aisia_env" {
  description = "Variables d'environnement à passer à la stack AISIA (extra_env de terraform-aisia-cluster / terraform-aisia-swarm) : AISIA_HARDWARE_PROFILE. Vide sans pool GPU."
  value       = local.aisia_hardware_profile != "" ? { AISIA_HARDWARE_PROFILE = local.aisia_hardware_profile } : {}
}

output "gpu_pools" {
  description = "Pools GPU déclarés : profil, type d'instance fournisseur, GPUs par nœud, VRAM par GPU, nombre de nœuds et liens (documentation, prix officiel)."
  value = {
    for n, p in local.gpu_pools : n => {
      profile       = p.profile
      instance_type = p.instance_type
      gpu_count     = p.gpu_count
      vendor        = p.vendor
      vram_gb       = try(p.spec.vram_gb, null)
      node_count    = p.node_count
      doc_url       = try(p.spec.doc_url, null)
      pricing_url   = try(p.spec.pricing_url, null)
    }
  }
}

output "gpu_pricing_urls" {
  description = "Page de prix officielle du fournisseur par pool GPU. Aucun prix n'est stocké dans ce module : le tarif dépend de la région, du contrat et du moment."
  value       = { for n, p in local.gpu_pools : n => try(p.spec.pricing_url, null) }
}

output "gpu_model_store_path" {
  description = "Chemin des modèles sur les nœuds GPU (disque local, jamais NFS)."
  value       = "/var/lib/aisia/models"
}

output "gpu_worker_ips" {
  description = "IPs publiques des workers GPU Swarm, par nœud (pool-indice)."
  value       = { for k, w in aws_instance.gpu_worker : k => w.public_ip }
}

output "gpu_swarm_label_commands" {
  description = "À exécuter sur un manager Swarm APRÈS le join de chaque worker GPU : pose les étiquettes de nœud (node.labels.*) qui pilotent le placement des services Ollama et vLLM d'AISIA."
  value = {
    for k, n in local.gpu_nodes : k => join(" ", [
      "docker node update",
      "--label-add aisia.gpu=yes",
      "--label-add aisia.gpu_class=${n.gpu_class}",
      "--label-add aisia.gpu_count=${n.gpu_count}",
      "--label-add aisia.gpu_vendor=${n.vendor}",
      "--label-add aisia.hardware_profile=${n.profile}",
      "--label-add aisia.ollama_cloud=yes",
      "--label-add aisia.vllm=yes",
      n.hostname,
    ])
  }
}
