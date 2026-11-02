# Projet MLOps — Évaluation continue d'un LLM local par LLM-as-a-judge

## 1. Contexte

Deux des quatre membres du groupe gèrent un serveur GPU de leur équipe de travail. Dans le cadre de ce projet, nous y mettons en place un LLM local, qui sera ensuite utilisé en mode prompt (mode sélectionné pour ce projet) par plusieurs personnes de cette équipe, notamment pour de la synthèse de documents.

Sans outillage, rien ne permettrait de savoir si ce LLM répond bien, si un changement de configuration l'améliore ou le dégrade, ni de reproduire un résultat obtenu quelques semaines plus tôt. Le projet construit cet outillage.

## 2. Sujet avancé

**Évaluation continue d'un LLM local par LLM-as-a-judge.**

Le cœur du projet est un LLM juge qui note automatiquement les réponses du LLM local selon des critères vérifiables. Sa fiabilité est contrôlée en le comparant à des notes humaines.

Le juge sera le LLM local lui-même, un LLM externe via API (sur données publiques uniquement), ou une combinaison des deux, selon les contraintes d'infrastructure et de temps. Nous sommes conscients que faire juger un modèle par lui-même n'est pas recommandé, car il tend à favoriser ses propres réponses : si nous retenons cette option, c'est un compromis assumé pour le cadre du cours, dont l'effet est mesuré contre les notes humaines.

Pour que cette évaluation soit exploitable, elle s'appuie sur trois briques MLOps :

- **Versioning** : tout ce qui influence une réponse est versionné : le serving, la version exacte du modèle, le prompt système et les paramètres de génération (température, longueur maximale), les prompts des juges et le dataset d'évaluation. Chaque score peut ainsi être relié à la configuration exacte qui a produit la réponse, et une évaluation peut être rejouée. Le code et les configurations sont dans Git ; les outils et la manière de versionner les données et les résultats d'expériences restent à définir.
- **Monitoring** : chaque requête est tracée dans Langfuse avec la version de la configuration qui l'a produite et ses métriques de performance (latence, tokens). Le juge note aussi un échantillon des vraies requêtes des utilisateurs, pour suivre la qualité en production.
- **Comparaison de versions** : quand on modifie le prompt ou les paramètres, à la main ou automatiquement avec DSPy, le juge note l'ancienne et la nouvelle version, et on garde la meilleure. La comparaison se fait sur le dataset : les deux versions sont notées sur exactement les mêmes documents.

## 3. Use case et périmètre

**Tâche : synthèse de documents techniques**, avec un format de sortie fixe commun à tous les documents.

| Source | Rôle | Juge possible |
|---|---|---|
| Articles scientifiques en accès libre, dans un domaine de l'équipe (analyse de mesures d'indentation ou orthodontie) | Cas principal, toutes les itérations | Local ou externe |
| Documents techniques ou de processus internes | Test de généralisation (optionnel) | Local uniquement, chiffres agrégés seulement dans le rapport |

L'évaluation porte sur des critères vérifiables (fidélité au document, présence des points clés, respect du format), pas sur le style, qui relève des préférences de chacun.

## 4. Architecture et outils

```mermaid
flowchart LR
    G[Git<br/>code, configurations] --> V[vLLM en Docker<br/>LLM sur 2 GPU]
    G --> L[Langfuse<br/>traces, versions, scores]
    U[Utilisateurs /<br/>script de trafic] --> V
    U -- traces --> L
    L --> J[LLM juge<br/>local ou externe]
    D[DSPy] -- nouvelles versions --> G
```
 
| Outil | Rôle |
|---|---|
| Git | Versioning du code et des configurations |
| Docker | Serving et stack reproductibles |
| vLLM | Serving du modèle sur les deux GPU |
| Langfuse (auto-hébergé) | Traces, versions actives des prompts et paramètres, dataset, scores, LLM-as-a-judge |
| DSPy | Génération automatique de nouvelles versions du prompt |
| LLM externe (API) | Juge sur données publiques (option) |

## 5. Itérations

**Itération 1 — Déploiement et baseline** (présentée au séminaire)
LLM déployé en Docker sur les deux GPU, configuration versionnée dans Git. Requêtes tracées dans Langfuse avec leurs versions. Premier prompt écrit à la main, premières mesures de performance.

**Itération 2 — LLM juge**
Constitution d'un dataset noté à la main, choix et configuration du juge, mesure de sa fiabilité par rapport aux notes humaines. Évaluation rejouable à partir d'une version donnée. Notation d'un échantillon des vraies requêtes.

**Itération 3 — Comparaison de versions**
Nouvelles versions du prompt et des paramètres, écrites à la main et générées avec DSPy, comparées à la version actuelle par le juge sur le dataset. La meilleure est gardée.

**Itération 4 — Généralisation** (optionnelle)
Application du juge et de la meilleure version aux documents internes.

## 6. Objectifs SMART

**Objectif global :** d'ici la présentation finale (date), mettre en place un LLM juge fiable et reproductible, qui évalue automatiquement les synthèses du LLM local et permet de comparer deux versions de sa configuration. Les objectifs O1 à O4 en détaillent les critères de réussite.

| Objectif | Spécifique | Mesurable | Atteignable | Pertinent | Temporel |
|---|---|---|---|---|---|
| **O1 — Traçabilité** | Tracer les requêtes de la tâche de synthèse avec leur version (prompt, paramètres, modèle) | 100 % des requêtes tracées ; latence (p50 et p95) mesurée avec 4 utilisateurs simultanés simulés | Fonctionnalités natives de Langfuse et vLLM | Sans savoir quelle version a produit une réponse, aucune évaluation n'est exploitable | Séminaire (*date*) |
| **O2 — Reproductibilité** | Reconstruire le système depuis une copie propre du dépôt et relancer l'évaluation | Reconstruction sans étape manuelle non documentée ; sur 3 exécutions de la même évaluation, le taux de réussite varie de 3 points au plus | Serving en Docker, configurations dans Git | Des résultats reproductibles sont comparables dans le temps | Mi-projet (*date*) |
| **O3 — Évaluation fiable** | Mesurer l'accord entre le juge et les notes humaines | Accord d'au moins 80 % sur chaque critère, avec son intervalle de confiance | Critères simples et vérifiables, petit dataset noté par deux experts du domaine | Le juge est le cœur du projet : s'il n'est pas fiable, ses scores n'ont aucune valeur | Mi-projet (*date*) |
| **O4 — Comparaison de versions** | Comparer au moins une nouvelle version à la version actuelle sur le dataset | Écart de taux de réussite et significativité statistique rapportés | Une seule comparaison, sur l'infrastructure déjà en place | Démontre l'usage du juge pour prendre une décision | Présentation finale (*date*) |

### Métriques utilisées

- **Latence p50 et p95** : temps de réponse d'une requête. Le p50 est la médiane (la moitié des requêtes sont plus rapides) ; le p95 est la valeur sous laquelle se trouvent 95 % des requêtes, il représente les cas lents ressentis par les utilisateurs.
- **Taux de réussite** : pourcentage de synthèses qui satisfont tous les critères du juge.
- **Points** : écart entre deux pourcentages. Passer de 85 % à 88 % de réussite, c'est un gain de 3 points.
- **Accord juge/humains** : pourcentage de cas où le juge donne la même note que les humains, critère par critère.
- **Intervalle de confiance** : fourchette dans laquelle se situe probablement la vraie valeur. Avec un petit dataset, elle est large : un accord de 80 % mesuré sur peu de cas peut correspondre à une valeur réelle sensiblement plus basse ou plus haute.
- **Significativité statistique** : indique si l'écart entre deux versions est réel ou s'il pourrait venir du hasard.

Les seuils sont des valeurs de départ, à ajuster une fois la baseline mesurée. Le gain de qualité obtenu est mesuré et rapporté comme résultat, mais n'est pas un objectif en soi.

## 7. Livrables (kickoff)

| Livrable | Contenu attendu |
|---|---|
| Présentation de séminaire (8 + 3 min) | Sujet avancé, objectifs SMART, baseline (itération 1) |
| Présentation finale (8 + 3 min) | Approfondissement théorique, analyse quantitative sur plusieurs itérations |
| Rapport (8 pages max.) | Sujet, use case, implémentation, analyse des résultats par itération |
| Code et configuration | Robustes et de bonne qualité |

## 8. À décider

Domaine des articles, juge
