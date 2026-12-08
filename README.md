<!-- GENERATED:09_publications:start -->
<!--
  GÉNÉRÉ — ne pas éditer à la main.
  Source: scripts/generate/09_publications.py
  Régénérer: python3 scripts/aisia.py regen
  Gate deploy: python3 scripts/release/deploy.py <ver> --mode docs
-->

# terraform-aws-aisia

> **Runtime mesuré le 8 décembre 2026** : `/health` **v6.14.49**. Registry public **6.14.49**, publié le 3 décembre 2026. Le code privé du monolithe est **v6.14.50** et n'est pas cette publication. Le tableau est un catalogue daté, pas un nombre de modèles utilisables — module registry — bootstrap AWS Swarm + substrat AISIA

## Cœur d'AISIA (identité produit)

AISIA est le **chef d'orchestre IA local-first** en **SaaS, BaaS et PaaS** : une requête entre, le meilleur modèle (local ou cloud) exécute, la réponse sort traçable et gouvernée. Déploiement Terraform sur AWS, Azure, Google Cloud, OVH ou Scaleway — ou instance opérée.

**Fonction première** : orchestrer chaque requête IA en **local-first** (Ollama sur cluster)
puis cloud si nécessaire — via `BanditRouter`, pas un simple reverse-proxy.

**Différenciation** : orchestration local-first — pas un proxy LLM stateless, et pas un proxy d'adresses IP. Le nombre de modèles du tableau est un catalogue daté, pas le nombre de modèles utilisables.

| vs proxy LLM | AISIA |
|--------------|-------|
| 1 provider fixe | **174** moteurs IA |
| Catalogue modèles | **9568** modèles |
| Modèles locaux dans ce catalogue daté | **44** / 167 catalogués |
| Stateless | Qdrant + audit AI Act + multi-tenant |
| SaaS opaque | Déployable Swarm/K8s — runtime mesuré **v6.14.49** le 8 décembre 2026 |

Documentation : [README racine](../../../../README.md) ·
[Product Identity](../../../../specification/03-Project-State/Product-Identity-AISIA.md)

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
  version = "6.14.49"

  org_id      = "acme"
  service_key = "C1"
  image_tag   = "v6.14.49"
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
| `image_tag` | Tag d'image AISIA à déployer | `string` | `"v6.14.49"` | non |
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

## Prérequis

- OpenTofu >= 1.7 ou Terraform >= 1.7
- Provider `hashicorp/aws ~> 5.0`
- Credentials AWS via env vars ou `~/.aws/credentials`
- Ports TCP 2377/7946 et UDP 7946/4789 ouverts entre nœuds (géré par le SG)

## Notes

- Le **join des workers** nécessite le token publié par le manager sur `/tmp/worker-token`
  après `docker swarm init`. Il n'est pas auto-joiné dans cette version (v1.0.0).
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
| `image_tag` | `string` | `"v6.14.49"` | Tag d'image AISIA à déployer (ex. v6.14.49). |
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
<!-- END_TF_DOCS -->

<!-- TF-MODULE-DOCS:09_publications -->
## Documentation AISIA

- **Documentation produit** : [aisia.fr/docs](https://aisia.fr/docs)
- **Référence API** : [api.aisia.fr/docs](https://api.aisia.fr/docs)
- **Provider Terraform** : [aisia-foundation/aisia](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs)
- **Guide d'implémentation** : [getting-started](https://registry.terraform.io/providers/aisia-foundation/aisia/latest/docs/guides/getting-started)
- **Version module / code** : **v6.14.49**
- **PROD LIVE documentaire** : **v6.14.49** (runtime mesuré le 8 décembre 2026 ; le code privé du monolithe est v6.14.50 et n'est pas cette publication)

<!-- TF-REGISTRY-STATUS -->
## Statut publication registry (honnête)

> Mesuré à la régénération docs · **version code TF** **v6.14.49** (`VERSION` modules + provider) · runtime mesuré **v6.14.49** le 8 décembre 2026.

| Artefact | Repo | Public registry.terraform.io |
|----------|------|------------------------------|
| Provider `aisia-foundation/aisia` | `6.14.49` | **6.14.49** |
| Module `terraform-aisia-cluster` (`cluster/aisia`) | `6.14.49` | **6.14.49** |
| Module `terraform-aisia-swarm` (`swarm/aisia`) | `6.14.49` | **6.14.49** |
| Module `terraform-aws-aisia` (`aisia/aws`) | `6.14.49` | **6.14.49** |
| Module `terraform-azure-aisia` (`aisia/azure`) | `6.14.49` | **6.14.49** |
| Module `terraform-google-aisia` (`aisia/google`) | `6.14.49` | **6.14.49** |
| Module `terraform-ovh-aisia` (`aisia/ovh`) | `6.14.49` | **6.14.49** |
| Module `terraform-scaleway-aisia` (`aisia/scaleway`) | `6.14.49` | **6.14.49** |

HCP privé (`app.terraform.io/AISIA`) : modules + provider publiés via `scripts/ops/publish_terraform.sh --apply` (mesuré hors ce tableau). Le module Google public se vérifie sur l'API registry avant d'écrire une couverture. Une version publiée ne dit pas que le produit est complet.

**Niveau de preuve** : seuls `terraform validate` et `terraform plan` sont visés par la preuve ; **aucun `apply` réel** n'a été exécuté sur un cloud (un `apply` sur AWS, Azure et Google est décidé depuis le 2026-11-30 et attend les comptes et le plafond de dépense du fondateur). Preuve reproductible : `scripts/ops/terraform_plan_proof.py --execute` (rapport daté par exemple de module ; un `plan` non rejoué ou qui exige des identifiants reste NON TESTÉ ou ÉCHOUÉ, jamais présenté comme réussi).

