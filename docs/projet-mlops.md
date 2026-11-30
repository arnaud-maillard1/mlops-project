# Projet MLOps — Évaluation continue d'un LLM local par LLM-as-a-judge

## 1. Contexte

Deux des quatre membres du groupe gèrent un serveur GPU de leur équipe de travail. Dans le cadre de ce projet, nous y mettons en place un LLM local, qui sera ensuite utilisé en mode prompt (mode sélectionné pour ce projet) par plusieurs personnes de cette équipe, notamment pour de la synthèse de documents.

Sans outillage, rien ne permettrait de savoir si ce LLM répond bien, si un changement de configuration l'améliore ou le dégrade, ni de reproduire un résultat obtenu quelques semaines plus tôt. Le projet construit cet outillage.

## 2. Sujet avancé

**Évaluation continue d'un LLM local par LLM-as-a-judge.**

L'idée est d'ajouter une couche MLOps au LLM local que nous mettons en place pour l'équipe de Hugo et Arnaud, afin d'évaluer et d'améliorer ses réponses en continu. Les requêtes sont tracées dans Langfuse, et un échantillon d'entre elles alimente un dataset annoté par l'équipe. Un juge LLM, validé par rapport à des labels humains, compare chaque nouvelle configuration (prompt système, paramètres) à celle en production. L'évaluation et la comparaison sont automatisées dans un pipeline CI, exécuté par un runner hébergé sur le serveur.

Le juge est le LLM local lui-même, appelé avec un prompt d'évaluation distinct. Nous savons que faire juger un modèle par lui-même n'est pas recommandé, car il tend à favoriser ses propres réponses. C'est un compromis assumé pour simplifier le projet : le modèle occupe les deux GPU, et en charger un second à côté n'est pas possible. Ce biais est mesuré par la validation du juge contre les annotations humaines.

Afin de mieux illustrer l'explication, voici le workflow imaginé :

1. **Production** : les utilisateurs envoient des requêtes, et le LLM répond avec la configuration actuelle (vN).
2. **Collecte** : la trace (entrée, réponse, version de la configuration) est stockée dans Langfuse. Un échantillon de traces de la tâche de synthèse est sélectionné régulièrement.
3. **Annotation** : les développeurs annotent les cas sélectionnés dans Langfuse selon des critères définis pour un cas d'usage précis (p. ex. cas d'usage : résumer un article scientifique ; critères : couverture, fidélité). Chaque critère reçoit la réponse OUI ou NON. L'ensemble des cas annotés forme alors un dataset.
4. **Dataset** : le dataset est exporté sous forme de fichier figé et versionné, puis divisé en un ensemble d'entraînement et un ensemble de validation.
5. **Validation du juge** : les développeurs ajustent le prompt du juge sur les cas annotés de l'ensemble d'entraînement, puis son accord avec les labels humains est mesuré sur l'ensemble de validation.
6. **Amélioration** : à partir des erreurs de l'ensemble d'entraînement, une nouvelle configuration (vN+1 : prompt système et autres paramètres définis dans `params.yaml`) est rédigée à la main ou générée avec DSPy.
7. **Évaluation (usage principal du juge LLM)** : vN et vN+1 répondent à l'ensemble de validation, et le juge validé à l'étape 5 évalue les réponses des deux versions.
8. **Décision** : vN+1 passe en production, via une étape manuelle, uniquement si elle obtient de meilleurs résultats avec une différence significative. La boucle recommence ensuite à partir de la production.

Ce projet de MLOps s'appuie donc sur ces piliers du MLOps :

- **Versioning** : tout ce qui influence une réponse est versionné : le serving, la version exacte du modèle, le prompt système et les paramètres de génération (température, longueur maximale), les prompts des juges et le dataset d'évaluation. Chaque score peut ainsi être relié à la configuration exacte qui a produit la réponse, et une évaluation peut être rejouée. Le code et les configurations sont dans Git. Le détail est décrit en section 7.
- **Monitoring** : chaque requête est tracée dans Langfuse avec la version de la configuration qui l'a produite et ses métriques de performance (latence, tokens).
- **Comparaison de versions** : quand on modifie le prompt ou les paramètres, à la main ou automatiquement avec DSPy, le juge note l'ancienne et la nouvelle version, et on garde la meilleure. La comparaison se fait sur le val set, dans les mêmes conditions (même dataset, même juge, même modèle, même mode de serving) : les deux versions sont notées sur exactement les mêmes documents.

## 3. Use case et périmètre

**Tâche : synthèse de documents techniques**

Le dataset est constitué à partir de demandes de synthèse envoyées par l'équipe du projet MLOps via le chat, sur des articles scientifiques en accès libre d'un domaine de l'équipe (analyse de mesures d'indentation ou orthodontie). Ces requêtes suivent le même chemin que celles des utilisateurs : elles sont tracées dans Langfuse, puis sélectionnées et annotées. Les requêtes réelles des autres utilisateurs pourront compléter le dataset par la suite.

L'évaluation porte sur des critères vérifiables (fidélité au document, présence des points clés, respect du format), pas sur le style, qui relève des préférences de chacun. Par exemple :

- **Fidélité** : chaque fait, chiffre et conclusion de la synthèse figure dans l'article, sans déformation (évaluée par le juge).
- **Couverture** : la synthèse contient chacun des points clés de l'article (évaluée par le juge).

Les **points clés** sont les 3 à 5 idées qu'une bonne synthèse d'un article doit contenir, par exemple son objectif, son résultat principal et sa limite principale. Un annotateur les rédige pour chaque article, avant de lire les synthèses. Le prompt du juge est le même pour tous les articles : les points clés lui indiquent ce qui compte dans un article donné. Sans eux, le juge déciderait lui-même de ce qui est important, et la couverture deviendrait un critère subjectif.

Les notes des utilisateurs (pouce levé ou baissé) sont hors périmètre : la qualité des réponses est mesurée uniquement par le juge, validé sur les annotations de l'équipe.

## 4. Outils

| Outil | Rôle |
|---|---|
| Git | Versioning du code, de la configuration (`params.yaml`, prompts compris), des datasets et des résumés des résultats |
| DVC | Pipeline d'évaluation : ne relance que les étapes dont les entrées ont changé, stocke les sorties par cas hors de Git, compare paramètres et métriques entre versions |
| Runner CI auto-hébergé | Lancement automatique du pipeline sur le serveur |
| Docker | Serving et stack reproductibles |
| vLLM | Serving du modèle sur les deux GPU |
| LiteLLM | Passerelle vers vLLM, envoi des traces à Langfuse |
| Langfuse (auto-hébergé) | Traces, annotation humaine, datasets, scores |
| DSPy | Génération automatique de nouvelles versions du prompt |

## 5. Itérations

**Itération 1 — Déploiement et baseline** (plan présenté au séminaire du 16.11.2026 ; traçabilité et baseline d'ici le 23.11.2026)
LLM déployé en Docker sur les deux GPU, configuration versionnée dans Git. Requêtes tracées dans Langfuse avec leurs versions. Premier prompt écrit à la main, premières mesures de performance.

**Itération 2 — LLM juge**
Constitution d'un dataset noté à la main, configuration du juge, mesure de sa fiabilité par rapport aux notes humaines. Évaluation rejouable à partir d'une version donnée.

**Itération 3 — Comparaison de versions**
Nouvelles versions du prompt et des paramètres, écrites à la main ou générées avec DSPy, comparées à la version actuelle par le juge sur le val set. Évaluation automatisée par le runner CI ; la meilleure version passe en production par une étape manuelle.

## 6. Objectifs SMART

**Objectif global :** d'ici la présentation finale (14.12.2026), mettre en place un LLM juge fiable, validé sur un dataset annoté par l'équipe, qui évalue automatiquement les synthèses du LLM local et permet de comparer deux versions de sa configuration. Les objectifs O1 à O4 en détaillent les critères de réussite.

| Objectif | Spécifique | Mesurable | Atteignable | Pertinent | Temporel |
|---|---|---|---|---|---|
| **O1 — Traçabilité** | Tracer les requêtes de la tâche de synthèse avec leur version (prompt, paramètres, modèle) | 100 % des requêtes tracées ; latence (p50 et p95) mesurée avec 4 utilisateurs simultanés simulés | Callback Langfuse natif de LiteLLM | Sans savoir quelle version a produit une réponse, aucune évaluation n'est exploitable | 14.12.2026 |
| **O2 — Dataset annoté** | Constituer un dataset à partir d'un échantillon de traces Langfuse, annoté OUI/NON sur chaque critère, exporté figé et divisé en train et val | Au moins 60 cas couvrant les deux domaines (indentation et orthodontie) ; k de Cohen ≥ 0,7 entre deux annotateurs sur un sous-ensemble commun de 20 cas ; export versionné, avec son hash dans `params.yaml` | Files d'annotation et datasets intégrés à Langfuse ; articles en accès libre, annotés par l'équipe | Le juge est validé contre ces labels : si deux humains ne s'accordent pas entre eux, l'accord du juge avec eux n'a pas de sens | 14.12.2026 |
| **O3 — Évaluation fiable** | Obtenir un juge dont les verdicts concordent avec les annotations humaines, critère par critère | k de Cohen ≥ 0,6 sur chaque critère, mesuré sur le val set (prompt du juge ajusté sur le train set uniquement), avec intervalle de confiance à 95 % et matrice de confusion | Critères binaires et vérifiables, petit dataset annoté par l'équipe | Le juge est le cœur du projet : s'il n'est pas fiable, ses scores n'ont aucune valeur | 14.12.2026 |
| **O4 — Comparaison automatisée** | Comparer au moins une nouvelle version à la version en production sur le val set, dans les mêmes conditions (dataset, juge, modèle, mode de serving) | Comparaison exécutée par le runner CI ; écart de taux de réussite et significativité statistique rapportés ; résultats stockés | Runner auto-hébergé sur le serveur existant ; pipeline qui réutilise le juge validé en O3 ; une seule comparaison exigée | Démontre l'usage du juge pour prendre une décision, de manière automatisée | Présentation finale (14.12.2026) |

### Métriques utilisées

- **Latence p50 et p95** : temps de réponse d'une requête. Le p50 est la médiane (la moitié des requêtes sont plus rapides) ; le p95 est la valeur sous laquelle se trouvent 95 % des requêtes, il représente les cas lents ressentis par les utilisateurs.
- **Taux de réussite** : pourcentage de synthèses qui satisfont tous les critères du juge.
- **Points** : écart entre deux pourcentages. Passer de 85 % à 88 % de réussite, c'est un gain de 3 points.
- **Accord juge/humains** : pourcentage de cas où le juge donne la même note que les humains, critère par critère. Avec des critères OUI/NON, il est gonflé par le hasard : un juge qui répond toujours OUI atteint 85 % si 85 % des synthèses sont bonnes.
- **k de Cohen** : accord corrigé du hasard, k = (p_o − p_e) / (1 − p_e). 0 = pas mieux que le hasard, 1 = accord parfait ; ≥ 0,6 est considéré comme un accord substantiel.
- **Intervalle de confiance** : fourchette dans laquelle se situe probablement la vraie valeur. Avec un petit dataset, elle est large : un accord de 80 % mesuré sur peu de cas peut correspondre à une valeur réelle sensiblement plus basse ou plus haute.
- **Significativité statistique** : indique si l'écart entre deux versions est réel ou s'il pourrait venir du hasard.

Les seuils sont des valeurs de départ, à ajuster une fois la baseline mesurée. Le gain de qualité obtenu est mesuré et rapporté comme résultat, mais n'est pas un objectif en soi.

## 7. Versioning et automatisation

Cette section résume le fonctionnement prévu ; il est décrit en détail dans `docs/ci-cd.md`, qui fait référence en cas de divergence.

### Ce qui est versionné

Tout est versionné dans Git ; les sorties par cas du pipeline sont gérées par DVC et référencées dans Git par `dvc.lock` :

| Élément | Où |
|---|---|
| Code du pipeline et de la CI | `eval/`, `dvc.yaml`, `.github/workflows/` |
| Configuration : modèle et sa révision, prompt système, paramètres de génération, juge (prompt et paramètres), version du dataset | `params.yaml` |
| Serving | `infra/service/`, copie du dépôt de l'équipe, et `UPSTREAM_COMMIT`, qui indique la version copiée |
| Stack MLOps : override Docker, configuration LiteLLM avec le callback Langfuse, Langfuse, installation du runner | `infra/mlops/` |
| Dataset (questions, points clés, annotations) | `datasets/<version>/` (train, val et provenance), exports figés depuis Langfuse par un script, avec le hash du val set dans `meta.json` ; la version utilisée est choisie dans `params.yaml` |
| Résultats d'évaluation, avec la configuration et les versions utilisées | Résumé de chaque évaluation (métriques, rapport, versions utilisées) dans `results/pr<N>_<version>/` ; réponses et verdicts par cas dans le remote DVC, référencés par `dvc.lock` ; les scores du juge sont aussi conservés dans Langfuse |

Exemple de `params.yaml` (valeurs illustratives) :

```yaml
version: summary-v1
model:
  name: Qwen/Qwen3.8-Flash-Next
  revision: <hugging-face-commit-hash>
  serving_mode: standard
generation:
  system_prompt: |
    You summarize technical documents using this exact structure: ...
  temperature: 0.2
  reasoning: off
  max_tokens: 1000
judge:
  version: judge-v1
  prompt: |
    You are evaluating the summary of a technical document. ...
  temperature: 0
dataset:
  version: v2
  sha256: <hash de datasets/v2/val.jsonl>
```

Le prompt système est le principal levier d'amélioration ; la température et le mode de raisonnement sont secondaires, et la longueur maximale n'est qu'une limite de sécurité. Changer le modèle servi demande de redémarrer le service : c'est une opération manuelle, et la CI refuse une PR qui modifie le modèle ou le mode de serving. Le bloc `model` de `params.yaml` ne règle donc pas le service, il décrit le modèle attendu : avant chaque évaluation, la CI vérifie que le modèle servi est bien celui-là.

Le pipeline ne lit jamais les annotations directement dans Langfuse, où elles continuent d'évoluer. Un script d'export les fige dans `datasets/<version>/`, avec le hash du val set dans `meta.json`. Utiliser une nouvelle version est une décision de l'équipe, distincte de l'export : elle indique cette version et son hash dans `params.yaml`. La CI vérifie ce hash et refuse toute modification d'une version déjà figée. La répartition entre train et val est déterminée par l'identifiant de chaque document (une empreinte de son texte, calculée par le script d'export), et non tirée au hasard à chaque export : toutes les réponses sur un même article restent du même côté d'une version à l'autre, et le juge n'est jamais validé sur un article sur lequel il a été ajusté. Le détail est décrit dans `docs/ci-cd.md`.

### Pipeline d'évaluation

Le pipeline (`eval/`) lit `params.yaml` et :

1. **valide le juge** contre les annotations humaines du val set, uniquement si le juge ou le dataset ont changé ; si le k de Cohen est inférieur à 0,6 sur un critère, le run s'arrête ;
2. **évalue la configuration** sur le val set ;
3. **la compare à la version en production** dans les mêmes conditions (même dataset, même juge, même modèle, même mode de serving), seulement si la PR modifie le prompt ou les paramètres de génération. Les résultats existants de la version en production sont réutilisés s'ils ont été obtenus dans ces conditions. Si la PR modifie le juge, le dataset ou le code d'évaluation, la version en production est réévaluée et devient la nouvelle référence, sans comparaison ;
4. **stocke les résultats** de chaque évaluation lancée sur une PR, avec la configuration et les versions utilisées. Un run lancé à la main, sans PR, sert au débogage et n'est pas stocké.

Les étapes du pipeline sont déclarées dans `dvc.yaml`. DVC ne relance que celles dont les entrées (scripts, dataset, sections de `params.yaml`) ont changé et restaure les autres depuis son cache : c'est ce qui permet de réutiliser les résultats de la version en production. Par exemple, un changement du juge ne relance que la validation du juge et le jugement, et les réponses déjà générées sont réutilisées. La comparaison porte sur deux révisions, ce qu'un pipeline DVC n'exprime pas : c'est une étape de la CI après le pipeline, qui récupère les verdicts de la version en production sur `main`.

DVC sert à exécuter le pipeline et à mettre ses sorties en cache (réponses et verdicts, stockés dans le remote DVC). Les datasets, petits et publics, restent dans Git, où leurs modifications sont relues dans la PR.

### Automatisation

Le serveur n'est pas accessible depuis un service de CI externe. Un **runner CI auto-hébergé**, installé sur le serveur comme service système, contacte lui-même la forge Git pour récupérer ses tâches. Il lance le pipeline à la demande, et automatiquement quand une nouvelle configuration est proposée pour `main`, puis publie le rapport là où la modification est relue. Le runner ne contient aucune logique d'évaluation, et le service LLM fonctionne sans lui.

Chaque modification de la configuration passe par une pull request. Le runner y évalue la modification, publie le rapport en commentaire, puis commit `dvc.lock` et le résumé des résultats (`results/pr<N>_<version>/`) sur la branche de la PR. Une PR ne change qu'un élément à la fois (génération, juge, dataset ou code d'évaluation), pour que l'effet mesuré lui soit attribuable ; la CI refuse une PR qui en change plusieurs.

La mise en production d'une nouvelle configuration reste une décision manuelle, prise seulement si elle est meilleure avec un écart significatif : c'est le merge de la PR (squash merge). Le commit sur `main` contient alors à la fois la configuration et les résultats qui la justifient, et devient la nouvelle référence ; un workflow le marque d'un tag `prod/<version>`. Si la PR est fermée sans merge, ses résultats restent accessibles depuis la PR et dans le remote DVC.

Le détail (déclencheurs, choix des étapes à relancer, structure des résultats, lien avec les commits) est décrit dans `docs/ci-cd.md`.

## 8. Livrables (kickoff)

| Livrable | Contenu attendu |
|---|---|
| Présentation de séminaire (8 + 3 min) | Sujet avancé, objectifs SMART, baseline (itération 1) |
| Présentation finale (8 + 3 min) | Approfondissement théorique, analyse quantitative sur plusieurs itérations |
| Rapport (8 pages max.) | Sujet, use case, implémentation, analyse des résultats par itération |
| Code et configuration | Robustes et de bonne qualité |

## 9. À décider

Domaine des articles, accès des deux membres extérieurs à l'équipe au serveur et à Langfuse (et donc au remote DVC), façon d'appliquer `params.yaml` au service en production.