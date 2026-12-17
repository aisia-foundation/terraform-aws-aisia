<!-- GENERATED:09_publications:start -->
<!--
  GÉNÉRÉ — ne pas éditer à la main.
  Source: scripts/generate/09_publications.py
  Régénérer: python3 scripts/aisia.py regen
  Gate deploy: python3 scripts/release/deploy.py <ver> --mode docs
-->

# terraform-aws-aisia

> **v6.14.52** — module registry — bootstrap AWS Swarm + substrat AISIA

## Cœur d'AISIA (identité produit)

**AISIA** signifie **Artificial Intelligence Smart Integration Architecture**.

AISIA est le **chef d'orchestre IA local-first** en **SaaS, BaaS et PaaS** : une requête entre, le meilleur modèle (local ou cloud) exécute, la réponse sort traçable et gouvernée. Déploiement Terraform sur AWS, Azure, Google Cloud, OVH ou Scaleway — ou instance opérée.

**Fonction première** : orchestrer chaque requête IA en **local-first** (Ollama sur cluster)
puis cloud si nécessaire — via `BanditRouter`, pas un simple reverse-proxy.

**Différenciation** : orchestration local-first — pas un proxy LLM stateless, et pas un proxy d'adresses IP. Le nombre de modèles du tableau est un catalogue daté, pas le nombre de modèles utilisables.

| vs proxy LLM | AISIA |
|--------------|-------|
| 1 provider fixe | **174** moteurs IA |
| Catalogue modèles | **7551** modèles en référence (sans doublon, cloud et local) |
| Modèles locaux configurés (`enabled: true`) | **26** / 103 catalogués |
| Stateless | Qdrant + audit AI Act + multi-tenant |
| SaaS opaque | Déployable Swarm/K8s |

Documentation : [aisia.fr/docs](https://aisia.fr/docs)

Pages publiques : [passerelle IA](https://aisia.fr/passerelle-ia) ·
[proxy LLM](https://aisia.fr/proxy-llm) ·
[comparatif des passerelles](https://aisia.fr/comparatifs/passerelles-llm) ·
[alternative à OpenRouter](https://aisia.fr/alternatives/openrouter) ·
[Claude Code, Cursor, VS Code](https://aisia.fr/integrations/claude-code-cursor-vscode) ·
[produit](https://aisia.fr/produit) ·
[tarifs](https://aisia.fr/pricing) ·
[API](https://aisia.fr/docs/api) ·
[MCP](https://aisia.fr/mcp)

AISIA n'a pas d'organisation sur Hugging Face. Le monolithe produit n'est pas un dépôt public.

```mermaid
flowchart LR
  App[Application] --> AISIA[AISIA orchestration]
  AISIA --> Local[Ollama local]
  AISIA --> Cloud[Providers cloud]
```


---
<!-- GENERATED:09_publications:end -->

## Architecture

```
VPC /16
  └─ Subnet public mono-AZ
       ├─ EC2 manager (docker swarm init, Traefik, worker-token)
       └─ EC2 worker × node_count (docker installé, join post-apply)
```

Security Group : SSH restreint + HTTP/HTTPS public + ports Swarm internes (VPC only).
Sortie : tout protocole vers le VPC, TCP 80/443 seulement vers `egress_cidr_blocks`.

## Usage

```hcl
provider "aws" {
  region = "eu-west-3"
}

module "aisia_aws_swarm" {
  source  = "aisia-foundation/aisia/aws"
  version = "6.14.52"

  org_id      = "acme"
  service_key = "C1"
  image_tag   = "v6.14.52"
  tier        = "saas"

  region          = "eu-west-3"
  node_count      = 2
  instance_flavor = "t3.large"
  ssh_public_key  = file("~/.ssh/id_rsa.pub")
}
```

**Post-apply** : récupérer le token Swarm et joindre les workers :
```bash
ssh ubuntu@$(tofu output -raw manager_ip) 'sudo cat /tmp/worker-token'
docker swarm join --token <TOKEN> <manager_private_ip>:2377
```

## Inputs

| Nom | Description | Type | Défaut | Requis |
|-----|-------------|------|--------|--------|
| `org_id` | Identifiant de l'organisation AISIA (tenant) | `string` | — | oui |
| `service_key` | Brique déployée (C1..C11) | `string` | — | oui |
| `runtime_kind` | edge \| compute \| compute-gpu \| data \| ops \| security | `string` | `"compute"` | non |
| `substrate` | Substrat cible (ce module = swarm) | `string` | `"swarm"` | non |
| `profile` | Profil de dimensionnement (S \| M \| L \| XL) | `string` | `"S"` | non |
| `node_count` | Nombre de workers Swarm (le manager est en plus) | `number` | `1` | non |
| `instance_flavor` | Type d'instance EC2 (manager + workers) | `string` | `"t3.large"` | non |
| `image_registry` | Registry des images AISIA | `string` | `"registry.aisia.fr"` | non |
| `image_tag` | Tag d'image AISIA à déployer | `string` | `"v6.14.52"` | non |
| `domain` | Domaine custom (vide = *.aisia.fr) | `string` | `""` | non |
| `tier` | Offre tarifaire (saas \| baas \| paas) | `string` | `"saas"` | non |
| `gpu_enabled` | Signal GPU — utiliser un instance_flavor GPU (g5.xlarge, p3.2xlarge) | `bool` | `false` | non |
| `region` | Région AWS (eu-west-3 = Paris, RGPD) | `string` | `"eu-west-3"` | non |
| `env` | Environnement pour tagging (prod \| staging \| dev) | `string` | `"prod"` | non |
| `cluster_name` | Préfixe des ressources AWS | `string` | `"aisia-swarm"` | non |
| `vpc_cidr` | CIDR du VPC (RFC1918) | `string` | `"10.40.0.0/16"` | non |
| `subnet_cidr` | CIDR du subnet public | `string` | `"10.40.1.0/24"` | non |
| `availability_zone` | AZ cible (vide = première AZ disponible) | `string` | `""` | non |
| `node_disk_size_gb` | Taille disque EBS root (GiB) | `number` | `50` | non |
| `ssh_public_key` | Clé publique SSH (OpenSSH). Vide = SSM uniquement | `string` | `""` | non |
| `ssh_allowed_cidr` | CIDR SSH optionnel ; `null` désactive SSH | `string` | `null` | non |
| `egress_cidr_blocks` | CIDR autorisés en sortie TCP 80/443 (le reste ne sort que vers le VPC) | `list(string)` | `["0.0.0.0/0"]` | non |
| `gpu_pools` | Pools de nœuds GPU optionnels pour les modèles à poids ouverts (voir § GPU) ; vide = aucun GPU | `map(object)` | `{}` | non |
| `primary_gpu_pool` | Pool dont le profil est exporté dans `AISIA_HARDWARE_PROFILE` (vide = premier par ordre alphabétique) | `string` | `""` | non |
| `gpu_ami_ssm_parameter` | Paramètre SSM public de l'AMI AWS Deep Learning GPU (pilote NVIDIA préinstallé) | `string` | `"/aws/service/deeplearning/ami/x86_64/base-oss-nvidia-driver-ubuntu-22.04/latest/ami-id"` | non |
| `gpu_ami_id` | AMI GPU imposée (épinglage reproductible) ; vide = résolue via SSM | `string` | `""` | non |

## Outputs

| Nom | Description | Sensible |
|-----|-------------|----------|
| `region` | Région AWS du déploiement | non |
| `node_count` | Nombre de workers (hors manager) | non |
| `manager_ip` | IP publique du manager Swarm | non |
| `manager_private_ip` | IP privée du manager (advertise-addr) | non |
| `worker_ips` | IPs publiques des workers | non |
| `vpc_id` | ID du VPC créé | non |
| `subnet_id` | ID du subnet public | non |
| `security_group_id` | ID du Security Group Swarm | non |
| `swarm_join_token_path` | Chemin du token sur le manager | non |
| `swarm_join_command` | Gabarit de commande join | non |
| `endpoints` | Endpoints HTTP/HTTPS/API sur le manager | non |
| `next_steps` | Étapes post-apply (join workers + deploy stack) | non |
| `aisia_hardware_profile` | Profil matériel du pool principal (ex. `h100-x8`), valeur de `AISIA_HARDWARE_PROFILE` | non |
| `aisia_env` | Map d'environnement à passer en `extra_env` à la stack AISIA (`AISIA_HARDWARE_PROFILE`) | non |
| `gpu_pools` | Pools GPU déclarés : profil, type d'instance, GPUs, VRAM, nœuds, liens doc et prix | non |
| `gpu_pricing_urls` | Page de prix officielle du fournisseur par pool (aucun montant dans le module) | non |
| `gpu_model_store_path` | Chemin des modèles sur les nœuds GPU (disque local, jamais NFS) | non |
| `gpu_worker_ips` | IPs des workers GPU Swarm, par nœud | non |
| `gpu_swarm_label_commands` | Commandes `docker node update --label-add …` à lancer sur un manager après le join | non |

## GPU : modèles à poids ouverts en local (v6.14.50)

Le module sait provisionner des pools de nœuds GPU **optionnels** pour exécuter localement les modèles à poids ouverts d'AISIA (Ollama, vLLM), des plus petits aux plus grands (multi-GPU). `gpu_pools = {}` (défaut) ne crée **aucune** ressource GPU. Substrats couverts : Swarm (racine) et `modules/k8s`. L'ancien couple `gpu_enabled` / `gpu_*` (pool unique) est conservé tel quel.

Catalogue des types d'instance, relu sur la documentation officielle du fournisseur le 2026-12-04. Une combinaison absente est **refusée au plan** avec la liste des profils offerts : aucun type non vérifié n'est proposé.

| GPU | GPUs par nœud | Profil AISIA | Type d'instance | Source |
|-----|---------------|--------------|-----------------|--------|
| NVIDIA L4 | 1 | `l4-x1` | `g6.xlarge` | [doc](https://aws.amazon.com/ec2/instance-types/g6/) |
| NVIDIA L4 | 4 | `l4-x4` | `g6.12xlarge` | [doc](https://aws.amazon.com/ec2/instance-types/g6/) |
| NVIDIA L4 | 8 | `l4-x8` | `g6.48xlarge` | [doc](https://aws.amazon.com/ec2/instance-types/g6/) |
| NVIDIA A10G | 1 | `a10g-x1` | `g5.xlarge` | [doc](https://aws.amazon.com/ec2/instance-types/g5/) |
| NVIDIA A10G | 4 | `a10g-x4` | `g5.12xlarge` | [doc](https://aws.amazon.com/ec2/instance-types/g5/) |
| NVIDIA A10G | 8 | `a10g-x8` | `g5.48xlarge` | [doc](https://aws.amazon.com/ec2/instance-types/g5/) |
| NVIDIA L40S | 1 | `l40s-x1` | `g6e.xlarge` | [doc](https://aws.amazon.com/ec2/instance-types/g6e/) |
| NVIDIA L40S | 4 | `l40s-x4` | `g6e.12xlarge` | [doc](https://aws.amazon.com/ec2/instance-types/g6e/) |
| NVIDIA L40S | 8 | `l40s-x8` | `g6e.48xlarge` | [doc](https://aws.amazon.com/ec2/instance-types/g6e/) |
| NVIDIA A100 40 Go | 8 | `a100-40g-x8` | `p4d.24xlarge` | [doc](https://aws.amazon.com/ec2/instance-types/p4/) |
| NVIDIA A100 80 Go | 8 | `a100-80g-x8` | `p4de.24xlarge` | [doc](https://aws.amazon.com/ec2/instance-types/p4/) |
| NVIDIA H100 | 1 | `h100-x1` | `p5.4xlarge` | [doc](https://aws.amazon.com/ec2/instance-types/p5/) |
| NVIDIA H100 | 8 | `h100-x8` | `p5.48xlarge` | [doc](https://aws.amazon.com/ec2/instance-types/p5/) |
| NVIDIA H200 | 8 | `h200-x8` | `p5e.48xlarge` | [doc](https://aws.amazon.com/ec2/instance-types/p5/) |

**Classes absentes chez ce fournisseur :** MI300X (AMD) : aucune offre EC2 retenue.

### Variables

| Variable | Rôle |
|----------|------|
| `gpu_pools` | Map `nom => { gpu_class, gpu_count, node_count, … }`. `gpu_class` : `l4`, `a10g`, `l40s`, `a100-40g`, `a100-80g`, `h100`, `h200`, `mi300x` ; `gpu_count` : 1, 2, 4 ou 8 ; `node_count` : nombre de nœuds ; `min_nodes` / `max_nodes` (K8s) : bornes de l'autoscaling, `min_nodes = 0` = mise à l'échelle à zéro ; `model_disk_gb` : disque local des modèles (défaut 500 Gio ; disque racine = 100 Gio d'OS + `model_disk_gb`) ; `spot` quand le fournisseur le permet. |
| `primary_gpu_pool` | Pool dont le profil est exporté dans `AISIA_HARDWARE_PROFILE` (défaut : premier pool par ordre alphabétique). |

Mise à l'échelle à zéro : Swarm : pas d'autoscaling d'instances (`node_count = 0` = pool sans nœud). EKS : `min_nodes = 0` borne le groupe géré ; la réduction effective à zéro exige Cluster Autoscaler ou Karpenter dans le cluster.

### Pilotes, toolkit et runtime

Swarm : AMI officielle AWS Deep Learning « Base OSS Nvidia Driver GPU » (Ubuntu 22.04, résolue par le paramètre SSM public `gpu_ami_ssm_parameter`), pilote NVIDIA préinstallé ; cloud-init ajoute NVIDIA Container Toolkit et le runtime Docker par défaut. EKS : AMI optimisée EKS `AL2023_x86_64_NVIDIA` (pilote et runtime fournis) ; le device plugin NVIDIA (ou GPU Operator) reste à installer dans le cluster.

### Placement et profil matériel

Le profil `<classe>-x<n>` (ex. `h100-x8`, `l4-x1`) est la valeur de **`AISIA_HARDWARE_PROFILE`**. La sortie `aisia_env` la fournit à la stack : `extra_env = module.<cluster>.aisia_env` sur `terraform-aisia-cluster` ou `terraform-aisia-swarm`.

Étiquettes posées sur les nœuds GPU (à cibler dans les contraintes de placement des services Ollama et vLLM) :

| Substrat | Étiquettes |
|----------|------------|
| Kubernetes | `aisia_pool=gpu`, `aisia_gpu=yes`, `aisia_gpu_class`, `aisia_gpu_count`, `aisia_gpu_vendor`, `aisia_hardware_profile`, `aisia_ollama_cloud=yes`, `aisia_vllm=yes` (clés avec soulignés) ; taint `nvidia.com/gpu=present:NoSchedule` (`amd.com/gpu` pour MI300X). |
| Swarm | Étiquettes **moteur** posées par cloud-init (`engine.labels.aisia.*`) ; étiquettes **de nœud** (`node.labels.aisia.gpu`, `aisia.gpu_class`, `aisia.gpu_count`, `aisia.gpu_vendor`, `aisia.hardware_profile`, `aisia.ollama_cloud=yes`, `aisia.vllm=yes`) à poser depuis un manager avec les commandes de la sortie `gpu_swarm_label_commands` après le join. |

### Stockage des modèles

Les modèles vivent sur le **disque local du nœud** (`/var/lib/aisia/models`, sortie `gpu_model_store_path`), jamais sur NFS/NAS : les datastores et les poids actifs restent sur disque local, conformément à la règle de localité du projet.

### Coût

Aucun prix n'est stocké dans ce module (il dépend de la région, du contrat et du moment). La sortie `gpu_pricing_urls` renvoie, par pool, la page de prix officielle : https://aws.amazon.com/ec2/pricing/on-demand/

### Exemples

- `examples/gpu-small` : 1× L4 ;
- `examples/gpu-large` : 8× H100.

### Ce qu'un `validate` ne prouve pas

Quota GPU du compte, disponibilité du type dans la région/zone, pilote réellement chargé (`nvidia-smi -L` sur le nœud) et placement effectif des services. Quotas d'instances à la demande « Running On-Demand G and VT » (G5/G6/G6e) et « P » (P4/P5) à demander par région ; capacité P5/P4de variable selon la région.

## Prérequis

- OpenTofu >= 1.7 ou Terraform >= 1.7
- Provider `hashicorp/aws ~> 5.0`
- Credentials AWS via env vars ou `~/.aws/credentials`
- Ports TCP 2377/7946 et UDP 7946/4789 ouverts entre nœuds (géré par le SG)

## Notes

- Le **join des workers** nécessite le token publié par le manager sur `/tmp/worker-token`
  après `docker swarm init`. Il n'est pas auto-joiné dans cette version du module.
  Itération suivante : publication du token dans S3 SSE-KMS pour auto-join.
- SSH est désactivé par défaut. Fournir un CIDR d'administration explicite ou utiliser SSM/console.
  **En production, restreindre à l'IP fixe admin.**
- Pour GPU : choisir un `instance_flavor` adapté (ex. `g5.xlarge` = 1x A10G,
  `p3.2xlarge` = 1x V100) et activer `gpu_enabled = true` pour signaler le besoin.

## Sécurité par défaut

Substrat Swarm (module racine) :

- **IMDSv2 obligatoire** sur le manager et les workers (`http_tokens = "required"`,
  2 sauts pour que les conteneurs Docker atteignent le service de métadonnées).
- **Pas d'IP publique implicite** : le subnet ne mappe plus d'IP publique au
  lancement ; seules les instances qui la demandent explicitement en reçoivent une.
- **Sortie bornée** : tout protocole vers le VPC, TCP 80/443 seulement vers
  `egress_cidr_blocks`. Le défaut reste Internet (`["0.0.0.0/0"]`) parce que les
  nœuds tirent paquets et images sans NAT ; c'est une exception trivy
  (`AVD-AWS-0104`) justifiée dans `main.tf`. **Durcir** : mettre le CIDR d'un
  proxy HTTP(S) ou d'un miroir de registres. Une autre sortie (SMTP, etc.) se
  déclare par une `aws_security_group_rule` sur `security_group_id`.

Sous-module `modules/k8s` (EKS + Aurora) :

| Variable | Défaut | Effet |
|----------|--------|-------|
| `cluster_endpoint_public_access` | `false` | API EKS privée (VPC, VPN, bastion). `true` exige `cluster_endpoint_public_access_cidrs`. |
| `cluster_endpoint_public_access_cidrs` | `[]` | CIDR d'administration autorisés sur l'endpoint public ; `0.0.0.0/0` refusé. |
| `node_security_group_enable_recommended_rules` | `true` | Garde la sortie complète des nœuds via NAT (exception trivy `AVD-AWS-0104` justifiée) ; `false` pour n'appliquer que vos règles. |
| `node_security_group_additional_rules` | `{}` | Règles explicites du groupe de sécurité des nœuds (format `terraform-aws-modules/eks`). |
| `db_kms_key_arn` | `null` | Aurora chiffré par une CMK dédiée créée par le module (rotation annuelle) ; sinon la clé fournie. |

> **Mise à niveau d'un déploiement existant** — changer la clé KMS d'un cluster
> Aurora le **recrée**. Pour un cluster déjà chiffré par `aws/rds`, passer l'ARN
> de cette clé dans `db_kms_key_arn` avant le `plan`. Passer l'API EKS en privé
> coupe l'accès `kubectl` depuis l'extérieur du VPC : fournir vos CIDR
> d'administration ou passer par un VPN/bastion. Les groupes de sécurité
> `internal` et `aurora` ne sortent plus que vers le VPC.

## Licence

[Mozilla Public License 2.0](LICENSE) — Copyright (c) 2026 AISIA (Sébastien Lambert).

## Référence des variables & sorties (auto-générée)

<!-- BEGIN_TF_DOCS -->
### Inputs (parité `variables.tf`)

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `org_id` | `string` | `—` | Identifiant de l'organisation AISIA (tenant). |
| `service_key` | `string` | `—` | Brique déployée (C1..C11). |
| `runtime_kind` | `string` | `"compute"` | edge | compute | compute-gpu | data | ops | security. |
| `substrate` | `string` | `"swarm"` | Substrat cible. Ce module provisionne le substrat 'swarm'. |
| `profile` | `string` | `"S"` | Profil de dimensionnement (S | M | L | XL). |
| `node_count` | `number` | `1` | Nombre de workers Swarm (le manager est en plus). |
| `instance_flavor` | `string` | `"t3.large"` | Type d'instance EC2 des nœuds Swarm (manager + workers). Ex : t3.large, m6i.xlarge. |
| `image_registry` | `string` | `"registry.aisia.fr"` | Registry des images AISIA. |
| `image_tag` | `string` | `"v6.14.52"` | Tag d'image AISIA à déployer (ex. v6.14.52). |
| `domain` | `string` | `""` | Domaine custom de l'org (vide = *.aisia.fr). |
| `tier` | `string` | `"saas"` | Offre tarifaire AISIA (saas | baas | paas). |
| `gpu_enabled` | `bool` | `false` | Signal GPU actif. Pour GPU sur Swarm, utiliser un instance_flavor GPU (ex. g5.xlarge, p3.2xlarge). |
| `region` | `string` | `"eu-west-3"` | Région AWS (eu-west-3 = Paris pour conformité RGPD). |
| `env` | `string` | `"prod"` | Environnement (prod | staging | dev). Utilisé pour le tagging AWS. |
| `cluster_name` | `string` | `"aisia-swarm"` | Nom logique du cluster Swarm (préfixe des ressources AWS). |
| `vpc_cidr` | `string` | `"10.40.0.0/16"` | CIDR du VPC (RFC1918). |
| `subnet_cidr` | `string` | `"10.40.1.0/24"` | CIDR du subnet public hébergeant les nœuds Swarm. |
| `availability_zone` | `string` | `""` | AZ cible du subnet (vide = première AZ disponible de la région). |
| `node_disk_size_gb` | `number` | `50` | Taille du disque EBS root des nœuds (GiB). |
| `ssh_public_key` | `string` | `""` | Clé publique SSH (contenu OpenSSH). Vide = pas de key pair (accès SSM uniquement). |
| `ssh_allowed_cidr` | `string` | `null` | CIDR optionnel autorisé pour SSH. Null désactive l'exposition SSH et impose SSM/console. |
| `egress_cidr_blocks` | `list(string)` | `["0.0.0.0/0"]` | CIDR autorisés en sortie TCP 80/443 (paquets, images, API). Le reste du trafic sortant est limité au VPC. Défaut Internet ; restreindre au CIDR d'un proxy ou d'un miroir pour durcir. |
| `gpu_pools` | `map(object({` | `{}` | Pools de nœuds GPU optionnels pour exécuter localement les modèles à poids ouverts : map nom du pool vers définition (gpu_class, gpu_count, node_count, disque des modèles…). Vide = aucun GPU, aucun coût. Le profil <classe>-x<n> est exporté dans AISIA_HARDWARE_PROFILE. |
| `primary_gpu_pool` | `string` | `""` | Pool dont le profil matériel est exporté dans AISIA_HARDWARE_PROFILE (sortie `aisia_env`). Vide = premier pool par ordre alphabétique. |
| `gpu_ami_ssm_parameter` | `string` | `"/aws/service/deeplearning/ami/x86_64/base-os…` | Paramètre SSM public de l'AMI GPU AWS Deep Learning (Ubuntu 22.04, pilote NVIDIA préinstallé). Lu seulement si gpu_pools est non vide et gpu_ami_id vide. Source : https://docs.aws.amazon.com/dlami/latest/devguide/find-dlami-id.html |
| `gpu_ami_id` | `string` | `""` | ID d'AMI GPU imposé (épinglage reproductible). Vide = résolu via gpu_ami_ssm_parameter. |

### Outputs (parité `outputs.tf`)

| Name | Description |
|------|-------------|
| `region` | Région AWS du déploiement. |
| `node_count` | Nombre de workers provisionnés (hors manager). |
| `manager_ip` | IP publique du manager Swarm. |
| `manager_private_ip` | IP privée du manager (advertise-addr Swarm + cible des join). |
| `worker_ips` | IPs publiques des workers Swarm. |
| `vpc_id` | ID du VPC AISIA Swarm. |
| `subnet_id` | ID du subnet public hébergeant les nœuds. |
| `security_group_id` | ID du Security Group Swarm. |
| `swarm_join_token_path` | — |
| `swarm_join_command` | Gabarit de commande join (le token réel est sur le manager). |
| `endpoints` | Endpoints applicatifs exposés par le manager (Traefik HTTP/HTTPS). |
| `next_steps` | Étapes post-apply : join workers + déploiement stack AISIA. |
| `aisia_hardware_profile` | Profil matériel AISIA du pool principal (ex. h100-x8), vide sans pool GPU. Valeur de AISIA_HARDWARE_PROFILE. |
| `aisia_env` | Variables d'environnement à passer à la stack AISIA (extra_env de terraform-aisia-cluster / terraform-aisia-swarm) : AISIA_HARDWARE_PROFILE. Vide sans pool GPU. |
| `gpu_pools` | Pools GPU déclarés : profil, type d'instance fournisseur, GPUs par nœud, VRAM par GPU, nombre de nœuds et liens (documentation, prix officiel). |
| `gpu_pricing_urls` | Page de prix officielle du fournisseur par pool GPU. Aucun prix n'est stocké dans ce module : le tarif dépend de la région, du contrat et du moment. |
| `gpu_model_store_path` | Chemin des modèles sur les nœuds GPU (disque local, jamais NFS). |
| `gpu_worker_ips` | IPs publiques des workers GPU Swarm, par nœud (pool-indice). |
| `gpu_swarm_label_commands` | À exécuter sur un manager Swarm APRÈS le join de chaque worker GPU : pose les étiquettes de nœud (node.labels.*) qui pilotent le placement des services Ollama et vLLM d'AISIA. |
<!-- END_TF_DOCS -->

<!-- TF-MODULE-DOCS:09_publications -->
## Documentation AISIA

- **Documentation produit** : [aisia.fr/docs](https://aisia.fr/docs)
- **Référence API** : [aisia.fr/docs/api](https://aisia.fr/docs/api)
- **Provider Terraform** : [aisia-foundation/aisia](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs)
- **Guide d'implémentation** : [getting-started](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs/guides/getting-started)
- **Version du module** : **v6.14.52**

<!-- TF-REGISTRY-STATUS -->
## Version et registre public

Cette page documente la version **v6.14.52**, commune au provider et aux modules. La page du registre indique la dernière version publiée.

| Artefact | Registre public |
|----------|-----------------|
| Provider `aisia-foundation/aisia` | [page du registre](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs) |
| Module `terraform-aisia-cluster` (`aisia-foundation/cluster/aisia`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/cluster/aisia/latest) |
| Module `terraform-aisia-swarm` (`aisia-foundation/swarm/aisia`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/swarm/aisia/latest) |
| Module `terraform-aws-aisia` (`aisia-foundation/aisia/aws`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/aws/latest) |
| Module `terraform-azure-aisia` (`aisia-foundation/aisia/azure`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/azure/latest) |
| Module `terraform-google-aisia` (`aisia-foundation/aisia/google`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/google/latest) |
| Module `terraform-ovh-aisia` (`aisia-foundation/aisia/ovh`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/ovh/latest) |
| Module `terraform-scaleway-aisia` (`aisia-foundation/aisia/scaleway`) | [page du registre](https://registry.terraform.io/modules/aisia-foundation/aisia/scaleway/latest) |

Une version publiée ne dit pas que le produit est complet.

**Niveau de preuve** : seuls `terraform validate` et `terraform plan` sont visés par la preuve ; **aucun `apply` réel** n'a été exécuté sur un cloud (un `apply` sur AWS, Azure et Google est décidé depuis le 2026-11-30 et attend les comptes et le plafond de dépense du fondateur). Preuve reproductible : `scripts/ops/terraform_plan_proof.py --execute` (rapport daté par exemple de module ; un `plan` non rejoué ou qui exige des identifiants reste NON TESTÉ ou ÉCHOUÉ, jamais présenté comme réussi).

