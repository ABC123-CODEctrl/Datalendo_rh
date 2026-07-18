# Document Insights — Projet RH Analytics DataLendo

Synthèse des résultats des 15 analyses SQL et recommandations RH.
Données : 1500 employés, 10 départements, 18 000 évaluations de performance, 200 départs enregistrés.
Référence temporelle utilisée pour les calculs « actuellement / aujourd'hui » : **17/07/2026**.

---

## 1. Vue d'ensemble des effectifs

- **1 300 employés actifs** sur un total historique de 1 500 (soit 86,7 %). 200 employés ont quitté l'entreprise (13,3 %).
- **24 départs enregistrés sur les 12 derniers mois** (17/07/2025 → 17/07/2026), un rythme cohérent avec ~200 départs répartis sur 8 à 9 ans de données.
- Les départs se répartissent presque à parts égales entre **involontaires (50,5 %)** et **volontaires (49,5 %)** — aucun signal fort d'un problème d'attractivité employeur en particulier, mais une part de licenciements/fins de contrat notable à surveiller.

## 2. Turnover par département

| Rang | Département | Taux de turnover |
|---|---|---|
| 1 (+ élevé) | Direction Générale | 17,7 % |
| 2 | Opérations | 15,3 % |
| 3 | Juridique | 14,9 % |
| 4 | Informatique | 14,5 % |
| ... | ... | ... |
| 9 | Ressources Humaines | 11,0 % |
| 10 (+ faible) | Ventes | 10,1 % |

**Constat clé :** la Direction Générale affiche le turnover le plus élevé (17,7 %), suivie de l'Opérationnel et du Juridique. Ventes et RH sont les plus stables. L'écart entre le département le plus touché et le plus stable reste modéré (17,7 % vs 10,1 %), ce qui suggère un phénomène diffus plutôt qu'une crise localisée dans un seul service.

## 3. Rémunération

- **Salaire moyen le plus élevé** : Finance (3 113 €), suivi de la Direction Générale (3 086 €) et du Service Client (3 046 €).
- **Salaire moyen le plus bas** : Marketing (2 691 €) et Opérations (2 711 €).
- Écart entre le département le mieux et le moins bien rémunéré : **~422 €/mois (~15,7 %)**.
- Point de vigilance : Marketing cumule à la fois le salaire moyen le plus bas et la performance moyenne la plus faible (73,83) — un lien rémunération/motivation est à investiguer.

## 4. Ancienneté

- **667 employés (44,5 % des effectifs)** ont plus de 5 ans d'ancienneté — une base d'expérience solide.
- La distribution poste × ancienneté montre que, pour tous les postes (Analyste, Développeur, Finance, Manager, RH), la majorité des employés a **plus de 3 ans d'ancienneté**, avec très peu de recrues (<1 an) à un instant donné — cohérent avec un rythme d'embauche régulier plutôt que des vagues ponctuelles.

## 5. Performance

- Le **score moyen par département est très homogène** (73,8 à 74,9 sur 100), sans département structurellement en difficulté sur la performance globale.
- **Segmentation des employés** : 15,2 % Faible (score moyen < 70), 75,7 % Moyen (70-80), 9,1 % Élevé (> 80). La majorité de l'effectif est dans la moyenne — peu d'employés en réelle difficulté, mais aussi peu de très hauts performeurs identifiés statistiquement.
- Le top employé sur les 3 derniers trimestres disponibles (2024) atteint un score de 98,3 (Direction Générale) ; l'employé le moins performant sur l'historique complet est à 59,4 (Informatique).
- **Aucun employé sans feedback en 2024** — couverture d'évaluation trimestrielle complète sur l'année la plus récente disponible dans les données.

## 6. Rétention par cohorte d'embauche

| Cohorte | Taille | Rétention |
|---|---|---|
| 2019 | 280 | 87,5 % |
| 2020 | 288 | 85,4 % |
| 2021 | 331 | 88,5 % |
| 2022 | 317 | 85,5 % |
| 2023 | 284 | 86,3 % |

La rétention est **stable dans le temps (85-89 %)**, sans dégradation visible sur les cohortes plus récentes — bon signal de fidélisation à moyen terme.

## 7. Recrutement

Le département qui recrute historiquement le plus est les **Ressources Humaines (164 embauches)**, suivi du Juridique (161) et des Ventes/Informatique (159 chacun). La Direction Générale recrute le moins (130).

---

## Recommandations RH

1. **Investiguer le turnover de la Direction Générale et des Opérations** (17,7 % et 15,3 %) : mener des entretiens de départ ciblés pour identifier si la cause est liée au management, à la charge de travail ou à des facteurs externes.
2. **Revoir la politique salariale du Marketing et des Opérations**, les deux départements les moins bien rémunérés — corréler avec leur score de performance et leur turnover pour arbitrer une revalorisation ciblée.
3. **Capitaliser sur les 667 employés à forte ancienneté (>5 ans)** : ce sont des relais naturels pour le mentorat et la transmission de compétences vers les nouvelles recrues.
4. **Suivre de près les ~9 % d'employés « Élevé »** en performance pour bâtir un plan de rétention/évolution dédié (risque de départ vers la concurrence si non reconnus).
5. **Accompagner les ~15 % d'employés en catégorie « Faible »** avec un plan de développement individuel plutôt qu'une seule sanction — le score moyen département reste homogène, donc le problème est individuel, pas structurel.
6. **Maintenir l'effort de rétention actuel** (85-89 % stable par cohorte) tout en surveillant si le taux baisse sur les cohortes 2024+ dès que les données seront disponibles.

---

## Limites et points de vigilance sur les données

- Le jeu de données est **synthétique/pédagogique** : 91 % des évaluations de performance (16 409 / 18 000) sont datées après la date de départ de l'employé concerné, et 2 621 sont antérieures à sa date d'embauche. Ceci indique que la table `performances` a été générée indépendamment du cycle de vie réel des employés (probablement une même trame trimestrielle 2022-2024 appliquée à tous, peu importe leur période réelle de présence).
- Conséquence directe : la réponse « 0 employé sans feedback en 2024 » (Q13) doit être lue comme un artefact de génération des données plutôt qu'une performance RH réelle à célébrer.
- Les dates de départ (table `turnover`/`employes`) s'étendent jusqu'en 2029, au-delà de la date réelle du jour (17/07/2026) — cohérent avec un jeu de données simulé sur un large horizon plutôt qu'un export réel figé à aujourd'hui.
- Ces limites n'invalident pas la méthodologie SQL (directement réutilisable sur des données réelles), mais elles doivent être mentionnées avant de communiquer les chiffres à un board ou un CODIR.
