# To keep in mind

- **Balance of the labels**: before validating the judge, check that each criterion has both values (roughly a third at least): with almost only `false`, Cohen's kappa is undefined or meaningless.
- **Agreement between annotators** (objective O2): 20 cases annotated by two people, kappa ≥ 0.7. Not implemented; the export keeps the oldest score, the scores keep their author.
- **Scores pagination**: `meta.cursor` in `LangfuseSource.scores()` is untested, check it once the queue has more than 100 scores.
- **Word count**: if the judge counts words badly, give it the word count (`{{word_count}}`), or compute the length label without the judge.

# Reste à faire

## Itération 2 : dataset et juge (O2, O3)

David :
- Annotation : au moins 30 cas (de base c'est 60), key points dans le commentaire Coverage, mots comptés avec un outil (texte affiché, sans symboles Markdown)
    - Équilibre des labels : des résumés de 150 à 250 mots (length = true) et des résumés avec erreurs (fidelity = false, p. ex. requêtes « résume et explique le contexte » pour pousser le modèle à ajouter des infos extérieures)

Robin:
- Accord entre annotateurs : un 2e annotateur sur un sous-ensemble commun (~15 cas), sans voir les scores du premier
- Script qui calcule le κ entre annotateurs (objectif ≥ 0.7)

Arnaud :
- Export v1 : vérifier l'équilibre des labels, les cas exclus, la pagination si plus de 100 scores
- PR dataset v1 : la CI valide le juge (κ ≥ 0.6 par critère sur val) et calcule la nouvelle référence
- Si le juge échoue : ajuster son prompt sur train, PR judge-v3

## Itération 3 : comparaison (O4)

Hugo (après le merge de la PR dataset v1) :
- PR summary-v2 : dans params.yaml, changer seulement system_prompt (écrit à partir des défauts vus dans le train set) et version: summary-v2
- La CI compare automatiquement v2 à v1 sur le val set (rapport dans la PR)
- Si v2 est significativement meilleure : merger, puis copier le system prompt dans Open WebUI ; sinon fermer la PR

## Itération 1, encore ouvert (O1)

Robin:
- Latence p50 et p95 avec 4 utilisateurs simulés

## Bonus
- DSPy, seulement s'il reste du temps après summary-v2