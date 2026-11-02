# meduse-llm

LLM local de l'équipe sur la station **meduse**, utilisable en **chat**, en **mode agent** et en **API**.

## Guide d'utilisation (équipe)

| Usage | Adresse |
|---|---|
| Chat | [https://meduse.einet.ad.eivd.ch](https://meduse.einet.ad.eivd.ch) |
| API et agents | `https://meduse.einet.ad.eivd.ch:8443/v1`, modèle `main` |

Le nom court `meduse` fonctionne aussi sur le réseau de l'école. Tout passe par meduse : les données ne quittent pas l'institut.

### 1. Obtenir ses accès

- **Chat** : créer un compte sur [https://meduse.einet.ad.eivd.ch](https://meduse.einet.ad.eivd.ch) (lien d'inscription sur la page de connexion), puis attendre la validation par un administrateur.
- **API et agent** : il faut une **clé personnelle**, à son nom.
  - Membres de la C03 : la créer soi-même dans l'interface LiteLLM, avec le compte admin partagé du Bitwarden (voir [Clés](#clés)).
  - Autres personnes : la demander à un administrateur.

  La clé ne se partage pas et ne va jamais dans Git, seulement dans une variable d'environnement. En cas de perte, la révoquer dans l'interface LiteLLM, ou prévenir un administrateur.

### 2. Installer le certificat (une fois par poste)

Sans lui, le navigateur affiche une alerte et l'API refuse la connexion. C'est le même certificat pour tout le monde. Cloner le dépôt, puis lancer le script de son système depuis le dossier `client/` :

```bash
git clone ssh://git@iai-gitlab.einet.ch:2224/fbg/meduse-llm.git
cd meduse-llm/client
```

Empreinte SHA-256 attendue : `1D:31:2E:5D:ED:3F:8E:34:1E:F2:C2:60:D4:56:8B:AC:A3:A1:06:59:1D:BB:9F:F6:08:FA:8D:05:96:51:01:27`

| Système | Commande, depuis le dossier `client/` |
|---|---|
| Linux (Fedora, Debian/Ubuntu, Gentoo, Arch), macOS | `bash install-meduse-cert.sh` |
| Windows | `powershell -ExecutionPolicy Bypass -File .\install-meduse-cert.ps1` |

Si vous téléchargez seulement le script depuis GitLab, sans cloner le dépôt, téléchargez aussi [`meduse-root.crt`](client/meduse-root.crt) et mettez-le dans le même dossier que le script.

Le script affiche l'empreinte et demande confirmation, installe le certificat pour le système (navigateurs, `curl`) et définit les variables nécessaires à Python et Node. Il peut être relancé sans risque. Ensuite : fermer complètement le navigateur et ouvrir un nouveau terminal.

Pour vérifier l'installation, lancer dans un nouveau terminal la commande de son système. Elle doit afficher `200`.

Linux, macOS :

```bash
curl -sS -o /dev/null -w '%{http_code}\n' https://meduse.einet.ad.eivd.ch
```

Windows, dans PowerShell :

```powershell
(Invoke-WebRequest https://meduse.einet.ad.eivd.ch -UseBasicParsing).StatusCode
```

Une erreur de certificat signifie que l'installation n'a pas fonctionné : relancer le script. Si la commande affiche `200` mais que le navigateur montre encore un avertissement, supprimer l'exception de sécurité acceptée auparavant pour meduse, ou importer `meduse-root.crt` dans le navigateur (Firefox : onglet **Autorités**).

### 3. Chat

Ouvrir [https://meduse.einet.ad.eivd.ch](https://meduse.einet.ad.eivd.ch) et choisir le modèle `main`. Le modèle réfléchit avant de répondre : sa réflexion s'affiche dans un bloc repliable. On peut joindre des documents à analyser ou à synthétiser. Les conversations sont stockées sur meduse.

### 4. API

Enregistrer sa clé, puis ouvrir un nouveau terminal.

Linux, macOS : ajouter à `~/.zshrc` (ou `~/.bashrc`) :

```bash
export MEDUSE_API_KEY="sk-..."   # personal key
```

Windows, dans PowerShell :

```powershell
[Environment]::SetEnvironmentVariable("MEDUSE_API_KEY", "sk-...", "User")   # personal key
```

Test rapide sous Linux et macOS :

```bash
curl https://meduse.einet.ad.eivd.ch:8443/v1/chat/completions \
  -H "Authorization: Bearer $MEDUSE_API_KEY" -H "Content-Type: application/json" \
  -d '{"model": "main", "messages": [{"role": "user", "content": "Hello"}]}'
```

Test rapide sous Windows, dans PowerShell :

```powershell
$body = @{ model = "main"; messages = @(@{ role = "user"; content = "Hello" }) } | ConvertTo-Json -Depth 5
$reply = Invoke-RestMethod https://meduse.einet.ad.eivd.ch:8443/v1/chat/completions -Method Post `
  -Headers @{ Authorization = "Bearer $env:MEDUSE_API_KEY" } -ContentType "application/json" -Body $body
$reply.choices[0].message.content
```

En Python, avec le SDK OpenAI (`pip install openai`), sur tous les systèmes :

```python
import os
from openai import OpenAI

client = OpenAI(base_url="https://meduse.einet.ad.eivd.ch:8443/v1", api_key=os.environ["MEDUSE_API_KEY"])
reply = client.chat.completions.create(
    model="main",
    messages=[{"role": "user", "content": "Hello"}],
    max_tokens=8000,  # leave room for the model's reasoning
)
message = reply.choices[0].message
print(message.content)                              # final answer
print(getattr(message, "reasoning_content", None))  # model's reasoning, kept separate
```

Prévoir un `max_tokens` large : la réflexion du modèle compte dans les tokens générés.

### 5. Agents de code : Qwen Code ou OpenCode

Deux agents au choix, avec la même adresse, la même clé et le modèle `main`. L'agent lit et modifie les fichiers **sur votre poste** ; meduse ne fait que générer les réponses. Par défaut, ces agents contactent aussi d'autres services : les réglages ci-dessous gardent le code et les échanges sur meduse.

#### Qwen Code

Installer Qwen Code (Node 20 ou plus récent) avec npm, plutôt qu'avec le script d'installation du site de Qwen, qui télécharge depuis un serveur d'Alibaba Cloud :

```bash
npm install -g @qwen-code/qwen-code
```

Ajouter à `~/.zshrc` (ou `~/.bashrc`) :

```bash
export OPENAI_BASE_URL="https://meduse.einet.ad.eivd.ch:8443/v1"
export OPENAI_API_KEY="$MEDUSE_API_KEY"
export OPENAI_MODEL="main"
export QWEN_USAGE_STATISTICS_ENABLED=false   # no usage statistics sent to Alibaba Cloud
```

Créer `~/.qwen/settings.json` :

```json
{
  "security": { "auth": { "selectedType": "openai" } },
  "privacy": { "usageStatisticsEnabled": false },
  "ui": { "enableUserFeedback": false }
}
```

- `selectedType: "openai"` : Qwen Code se connecte à meduse. Ne jamais choisir une connexion avec un compte qwen.ai ou Alibaba Cloud : le code partirait chez eux.
- `usageStatisticsEnabled: false` : Qwen Code envoie par défaut des statistiques d'usage (outils utilisés, durées, modèle, mais ni le code ni les messages) à un service d'Alibaba Cloud. Ce réglage et la variable `QWEN_USAGE_STATISTICS_ENABLED` les coupent.
- `enableUserFeedback: false` : pas de demande d'avis envoyée à Qwen.

Lancer `qwen` dans le dossier du projet.

#### OpenCode

Installer OpenCode :

```bash
npm install -g opencode-ai
```

Créer `~/.config/opencode/opencode.json` :

```json
{
  "$schema": "https://opencode.ai/config.json",
  "model": "meduse/main",
  "small_model": "meduse/main",
  "share": "disabled",
  "disabled_providers": ["opencode"],
  "provider": {
    "meduse": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "meduse",
      "options": {
        "baseURL": "https://meduse.einet.ad.eivd.ch:8443/v1",
        "apiKey": "{env:MEDUSE_API_KEY}"
      },
      "models": { "main": { "name": "main" } }
    }
  }
}
```

- `share: "disabled"` : interdit de publier une conversation sur les serveurs d'OpenCode (liens de partage).
- `disabled_providers` et `small_model` : OpenCode n'utilise que meduse, même pour les petites tâches comme les titres de conversation. Sans ces lignes, il peut passer par son service en ligne (OpenCode Zen).
- Ne pas ajouter d'autre fournisseur avec `/connect`.

La clé est lue dans `MEDUSE_API_KEY` (point 4). Lancer `opencode` dans le dossier du projet.

### 6. À savoir

- Le service peut être indisponible quelques minutes quand les administrateurs changent de mode (`standard` ou `solo`).
- Le modèle peut se tromper : vérifier ses réponses, surtout les chiffres et les références.
- Problème de certificat : relancer le script du point 2, puis redémarrer le navigateur et le terminal.

---

# Administration

La suite concerne les administrateurs de meduse. La section [Clés](#clés) sert aussi aux membres de la C03.

## Vue d'ensemble

```
CHAT   navigateur ──HTTPS──► Caddy ─► Open WebUI ─► LiteLLM ─► vLLM ─► GPU
AGENT  Qwen Code (poste) ──HTTPS──► Caddy ─► LiteLLM ─► vLLM ─► GPU
API    app ──HTTPS──► Caddy ─► LiteLLM ─► vLLM ─► GPU
                                    └─► Postgres (clés, usage)
```

| Service | Rôle |
|---|---|
| `caddy` | HTTPS interne, seule porte d'entrée (443 : chat, 8443 : API) |
| `open-webui` | Chat de l'équipe (comptes, historique, fichiers) |
| `litellm` | Passerelle : clés personnelles, alias `main`, suivi d'usage |
| `postgres` | Base de LiteLLM |
| `vllm-standard` / `vllm-solo` | Moteur d'inférence, **un seul actif à la fois** |

Tous les clients utilisent le modèle `main`, quel que soit le mode actif.

## Modes

| Mode | Modèle | GPU | Usage |
|---|---|---|---|
| `standard` | Qwen3.8-Flash-Next (4 bits AWQ/GPTQ) | RTX PRO 5000 + RTX 6000 Ada | Par défaut |
| `solo` | Qwen3.8-27B (FP8 officielle) | RTX PRO 5000 seule | Quand l'Ada sert à l'entraînement |

```bash
./switch-mode.sh standard   # or: ./switch-mode.sh solo
```

La bascule coupe le service quelques minutes, le temps de charger le modèle.

## Structure

```
meduse-llm/
├── compose.yaml          # whole stack, modes as Compose profiles
├── .env                  # versions, models, GPU UUIDs (versioned, no secrets)
├── switch-mode.sh        # switch between standard and solo
├── client/               # certificate install scripts for team machines
├── litellm/config.yaml   # alias "main" -> vLLM
├── caddy/Caddyfile       # HTTPS routing
└── secrets/              # *.env.example templates only; real *.env files are git-ignored
```

## Prérequis sur l'hôte

- Pilote Nvidia récent (pas besoin d'installer CUDA sur l'hôte)
- Docker Engine et Docker Compose v2
- NVIDIA Container Toolkit, vérifié avec `docker run --rm --gpus all ubuntu nvidia-smi`
- Mode persistance des GPU : `sudo nvidia-smi -pm 1`
- Pare-feu : seuls SSH, 443 et 8443 sont ouverts
- Adresse officielle `meduse.einet.ad.eivd.ch` (DNS de l'école, valable sur tout le campus). `meduse` et `meduse.local` (mDNS, même salle uniquement) sont aussi acceptés

## Installation

**1. Configuration.** Remplir le `.env` : tags d'images figés, UUID des GPU (`nvidia-smi -L`), dépôts et révisions des modèles, parseur d'outils indiqué sur la page de chaque modèle.

**2. Secrets.** Copier les modèles, puis remplacer chaque `change-me` par une valeur différente :

```bash
for f in secrets/*.env.example; do cp "$f" "${f%.example}"; done
chmod 600 secrets/*.env
```

| Secret | Fichier | Générer avec |
|---|---|---|
| `POSTGRES_PASSWORD` | `postgres.env`, et le même dans `DATABASE_URL` de `litellm.env` | `openssl rand -hex 24` |
| `LITELLM_MASTER_KEY` | `litellm.env` | `echo "sk-$(openssl rand -hex 24)"` |
| `LITELLM_SALT_KEY` | `litellm.env` (ne jamais la changer une fois définie) | `echo "sk-$(openssl rand -hex 24)"` |
| `WEBUI_SECRET_KEY` | `open-webui.env` | `openssl rand -hex 24` |

`OPENAI_API_KEY` de `open-webui.env` se remplit à l'étape 5. Vérifier qu'il ne reste rien : `grep change-me secrets/*.env` ne doit rien afficher. Garder une copie de `LITELLM_MASTER_KEY` et `LITELLM_SALT_KEY` dans un gestionnaire de mots de passe.

**3. Modèles.** Les conteneurs tournent hors ligne : les modèles sont téléchargés à l'avance sur l'hôte.

```bash
HF_HOME=/srv/models/hf hf download <repo> --revision <sha>
```

**4. Démarrage.**

```bash
docker compose up -d postgres litellm caddy
./switch-mode.sh solo
curl http://127.0.0.1:8000/v1/models
```

**5. Clé d'Open WebUI.** Créer une clé LiteLLM dédiée à Open WebUI, en ligne de commande (voir [Clés](#clés)), la mettre dans `secrets/open-webui.env`, puis démarrer Open WebUI :

```bash
docker compose up -d open-webui
```

Cette clé n'est lue qu'au tout premier démarrage d'Open WebUI ; ensuite, elle se change dans ses réglages d'administration. Le premier compte créé sur [https://meduse.einet.ad.eivd.ch](https://meduse.einet.ad.eivd.ch) devient administrateur.

**6. Certificat.** Caddy utilise sa propre autorité de certification interne. Copier son certificat racine dans `client/`, noter son empreinte dans le [guide d'utilisation](#2-installer-le-certificat-une-fois-par-poste), puis commiter. Le certificat n'est pas secret.

```bash
docker compose cp caddy:/data/caddy/pki/authorities/local/root.crt ./client/meduse-root.crt
openssl x509 -in client/meduse-root.crt -noout -fingerprint -sha256
```

Ce certificat ne change que si le volume `caddy-data` est supprimé : ne jamais le supprimer, sinon tous les postes doivent réinstaller le nouveau certificat.

**7. Compte admin de LiteLLM.** Au départ, l'interface de LiteLLM accepte l'utilisateur `admin` avec la clé maître comme mot de passe. On remplace cet accès par un compte admin partagé :

1. Se connecter sur [https://meduse.einet.ad.eivd.ch:8443/ui](https://meduse.einet.ad.eivd.ch:8443/ui) avec `admin` et la clé maître.
2. **Internal Users** > **+ Invite User** : email partagé de l'équipe, rôle *Proxy Admin*.
3. Ouvrir le lien d'invitation affiché et définir le mot de passe (au moins 12 caractères, avec majuscule, minuscule, chiffre et caractère spécial). Ranger l'email et le mot de passe dans le Bitwarden de l'institut, collection C03.
4. Se déconnecter, puis vérifier la connexion avec l'email et le mot de passe.
5. Seulement ensuite : ajouter `disable_env_credential_login: true` sous `general_settings` dans `litellm/config.yaml`, puis `docker compose up -d --force-recreate litellm` et commiter. La connexion `admin` + clé maître est alors refusée sur l'interface ; la clé maître reste valable pour l'API.

Si plus personne ne peut se connecter à l'interface : retirer cette ligne et relancer la même commande.

## Clés

Une clé par personne et par application. Elle se crée dans l'interface de LiteLLM ou en ligne de commande.

### Avec l'interface LiteLLM

1. Ouvrir [https://meduse.einet.ad.eivd.ch:8443/ui](https://meduse.einet.ad.eivd.ch:8443/ui). Si la page ne s'affiche pas, vérifier que l'adresse commence bien par `https://` : le navigateur retire parfois le `s`, et meduse refuse les connexions en `http://`.
2. Se connecter avec le compte admin partagé : email et mot de passe dans le Bitwarden de l'institut, collection C03.
3. **Virtual Keys** > **Create New Key** : **Key Name** `prenom-nom` (ou nom de l'application), modèle `main`. Puis, dans **Optional Settings**, ouvrir **Advanced Settings** tout en bas et mettre **Max Parallel Requests** à 4.
4. Copier la clé tout de suite, elle ne s'affiche qu'une fois, et la transmettre à la personne.

Le même écran permet de limiter et de révoquer les clés, et de suivre l'usage de chacun.

### En ligne de commande

Il faut la clé maître (`LITELLM_MASTER_KEY`). Elle se trouve sur meduse dans `/srv/meduse-llm/secrets/litellm.env`. Elle donne tous les droits : ne jamais l'afficher, ni la copier dans un script ou dans Git.

Sur meduse, depuis `/srv/meduse-llm` :

```bash
LITELLM_MASTER_KEY=$(grep '^LITELLM_MASTER_KEY=' secrets/litellm.env | cut -d= -f2-)
curl -X POST https://meduse:8443/key/generate \
  --cacert client/meduse-root.crt --resolve meduse:8443:127.0.0.1 \
  -H "Authorization: Bearer $LITELLM_MASTER_KEY" -H "Content-Type: application/json" \
  -d '{"key_alias": "prenom-nom", "models": ["main"], "max_parallel_requests": 4}'
```

La clé créée est dans le champ `key` de la réponse.

## Exploitation

| Action | Commande |
|---|---|
| État des services | `docker compose --profile standard --profile solo ps` |
| Logs | `docker compose logs -f litellm` · `docker compose --profile solo logs -f vllm-solo` |
| Changer de mode | `./switch-mode.sh standard\|solo` |
| Tout arrêter | `docker compose --profile standard --profile solo down` |

**Entraîner sur l'Ada :** passer en mode `solo`, puis lancer l'entraînement avec `CUDA_VISIBLE_DEVICES=<UUID de l'Ada>`.

**Mettre à jour une image :** changer le tag dans `.env`, puis `docker compose pull && docker compose up -d`, et commiter.

**Changer de modèle :** télécharger la nouvelle révision, modifier `.env`, relancer `./switch-mode.sh <mode>`, puis commiter. Un changement de configuration correspond toujours à un commit, ce qui permet de revenir en arrière.

**Sauvegarde :** les données à conserver sont dans les volumes `postgres-data` (clés, usage) et `open-webui-data` (comptes, conversations).

```bash
docker compose exec postgres pg_dump -U litellm litellm > backup-litellm.sql
```