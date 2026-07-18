# Projet RH Analytics — DataLendo

Analyse SQL des effectifs, du turnover et de la performance RH de DataLendo, répondant aux 15 questions business posées par le service RH.

## Structure du dépôt

```
.
├── README.md                          # ce fichier
├── INSIGHTS.md                        # synthèse des résultats et recommandations RH
├── data/
│   ├── employes.csv                   # source brute (ré-encodée en UTF-8)
│   ├── departements.csv                # source brute (ré-encodée en UTF-8)
│   ├── performances.csv                # source brute (ré-encodée en UTF-8)
│   ├── turnover.csv                    # source brute (ré-encodée en UTF-8)
│   ├── employes_enrichi.csv            # dataset enrichi (livrable)
│   ├── analyses_rh.sql                 # scripts SQL complets, une requête par question (livrable)
│   ├── rh_datalendo.db                 # base SQLite chargée avec les 4 tables
│   └── resultats_requetes/             # résultat de chaque requête Q1 à Q15, exporté en CSV
└── "SQL - Analyse RH DataLendo (2).docx"   # brief de mission original
```

## Tables sources

| Table | Lignes | Description |
|---|---|---|
| `employes` | 1 500 | id, nom, prénom, poste, département, date d'embauche, date de départ, salaire |
| `departements` | 10 | id, nom, manager, budget |
| `performances` | 18 000 | évaluations trimestrielles (score /100, objectifs atteints) — 12 évaluations par employé |
| `turnover` | 200 | départs (date, type volontaire/involontaire, ancienneté) — correspond 1-pour-1 aux 200 employés ayant une `date_depart` renseignée dans `employes` |

## Schéma relationnel (ER)

```mermaid
erDiagram
    DEPARTEMENTS ||--o{ EMPLOYES : "emploie"
    EMPLOYES ||--o{ PERFORMANCES : "est évalué par"
    EMPLOYES ||--o| TURNOVER : "a quitté via"

    DEPARTEMENTS {
        int id_departement PK
        string nom_departement
        string manager
        float budget
    }
    EMPLOYES {
        int id_employe PK
        string nom
        string prenom
        string poste
        int departement_id FK
        date date_embauche
        date date_depart "NULL si actif"
        float salaire
    }
    PERFORMANCES {
        int id_performance PK
        int id_employe FK
        date date_evaluation
        float score
        bool objectifs_atteints
    }
    TURNOVER {
        int id_depart PK
        int id_employe FK
        date date_depart
        string type_depart "volontaire / involontaire"
        int anciennete
    }
```

`employes.departement_id` référence `departements.id_departement` (1 département → N employés). `performances.id_employe` et `turnover.id_employe` référencent `employes.id_employe` (1 employé → N évaluations, 1 employé → 0 ou 1 départ).

## Méthodologie

1. **Récupération des données** : les 4 fichiers CSV ont été téléchargés depuis les liens Google Drive fournis dans le brief.
2. **Correction d'encodage** : les fichiers sources étaient encodés en **Latin-1 / Windows-1252** (accents corrompus en UTF-8). Ils ont été ré-encodés en UTF-8 avant tout traitement.
3. **Chargement** : les 4 CSV ont été chargés dans une base **SQLite** (`rh_datalendo.db`) avec un schéma relationnel explicite (clés primaires/étrangères). Les champs `date_depart` vides ont été convertis en `NULL` (et non en chaîne vide) pour permettre des filtres SQL corrects sur le statut actif/inactif.
4. **Analyses** : les 15 requêtes du brief ont été écrites et exécutées dans `data/analyses_rh.sql`, chacune commentée et documentée avec ses hypothèses.
5. **Enrichissement** : un dataset employé enrichi (`employes_enrichi.csv`) a été généré avec les colonnes dérivées demandées.
6. **Restitution** : synthèse des résultats et recommandations dans `INSIGHTS.md`.

## Hypothèses retenues

- **Employé actif** = `date_depart IS NULL`.
- **Date de référence** pour tous les calculs « actuellement / aujourd'hui » (Q1, Q2, Q5, ancienneté) : **17/07/2026** (date réelle du jour de l'analyse).
- **« 12 derniers mois »** (Q2) = fenêtre glissante [17/07/2025 ; 17/07/2026].
- **Turnover par département** (Q3) = nb de départs historiques du département ÷ (effectif actif + nb de départs), exprimé en %. C'est un taux de rotation cumulé sur toute la période disponible, pas un taux annualisé.
- **Salaire moyen par département** (Q4) = calculé sur les employés **actuellement actifs uniquement** (reflète la masse salariale en cours, pas l'historique).
- **« 3 derniers trimestres »** (Q7) = les 3 dernières dates d'évaluation présentes dans les données (2024-04-01, 2024-07-01, 2024-10-01), car les données de performance s'arrêtent au 2024-10-01 (il n'existe pas de données 2025/2026).
- **Performance historique** (Q8) = moyenne de **toutes** les évaluations disponibles pour l'employé (vision long terme, plus stable qu'un seul trimestre).
- **Cohorte d'embauche** (Q9, Q15) = année de la `date_embauche`.
- **« Cette année »** (Q13) = 2024, dernière année couverte par les données de performance.
- **Segmentation de performance** (Q14) : Faible < 70 · Moyen 70-80 · Élevé > 80, seuils choisis à partir de la distribution observée des scores moyens par employé (percentile 10 ≈ 68,8 ; percentile 90 ≈ 79,8).
- **Ancienneté** = `(COALESCE(date_depart, date_du_jour) - date_embauche) / 365.25`, en années, pour les actifs comme pour les partis.

## Transformations / colonnes dérivées du dataset enrichi

`data/employes_enrichi.csv` contient, en plus des colonnes sources :

| Colonne | Calcul |
|---|---|
| `statut` | `Actif` si `date_depart` est nul, sinon `Parti` |
| `anciennete_annees` | voir hypothèse ci-dessus |
| `cohorte_embauche` | année de `date_embauche` |
| `score_performance_moyen` | moyenne de toutes les évaluations de l'employé |
| `nb_evaluations` | nombre d'évaluations reçues |
| `nb_objectifs_atteints` | nombre d'évaluations où l'objectif a été atteint |
| `categorie_performance` | Faible / Moyen / Élevé selon `score_performance_moyen` |
| `type_depart` | volontaire / involontaire si l'employé a quitté l'entreprise, sinon vide |

## Limite connue du jeu de données (à lire avant toute communication externe des chiffres)

Le jeu de données est manifestement **synthétique** : 91 % des évaluations de performance sont datées après la date de départ de l'employé concerné (et certaines avant sa date d'embauche), ce qui montre que la table `performances` a été générée sur une trame trimestrielle fixe (2022-01 → 2024-10, 12 évaluations/employé) indépendamment du cycle de vie réel de chaque employé. Cela n'affecte pas la validité des requêtes SQL elles-mêmes (directement réutilisables sur des données réelles), mais explique certains résultats en apparence « trop propres » (ex. Q13 : 0 employé sans feedback en 2024). Voir la section « Limites » d'`INSIGHTS.md` pour le détail.

## Comment reproduire l'analyse

```bash
# 1. Charger les CSV dans SQLite (voir data/ pour le script d'import détaillé)
# 2. Exécuter les requêtes
sqlite3 data/rh_datalendo.db < data/analyses_rh.sql
```

Toutes les requêtes sont écrites en SQL standard (CTE, window functions via `strftime`/`julianday`) et sont portables vers PostgreSQL ou MySQL moyennant l'adaptation des fonctions de date (`julianday`/`strftime` → `AGE`/`DATE_PART` sous PostgreSQL, `DATEDIFF`/`DATE_FORMAT` sous MySQL).
