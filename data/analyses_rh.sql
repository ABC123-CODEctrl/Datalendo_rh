-- =====================================================================
-- Projet RH Analytics - DataLendo
-- Scripts SQL complets répondant aux 15 questions business du service RH
-- SGBD cible : SQLite (compatible avec adaptation mineure sur PostgreSQL/MySQL)
-- Date de référence pour les calculs "actuellement" / "aujourd'hui" : 2026-07-17
-- =====================================================================


-- =====================================================================
-- Q1. Combien d'employés sont actuellement actifs ?
-- Hypothèse : un employé est "actif" si sa date_depart est NULL.
-- =====================================================================
SELECT COUNT(*) AS nb_employes_actifs
FROM employes
WHERE date_depart IS NULL;


-- =====================================================================
-- Q2. Combien de départs avons-nous eu sur les 12 derniers mois ?
-- Hypothèse : référence = 2026-07-17 (date du jour). Fenêtre = [2025-07-17 ; 2026-07-17].
-- =====================================================================
SELECT COUNT(*) AS nb_departs_12_derniers_mois
FROM turnover
WHERE date_depart BETWEEN date('2026-07-17', '-12 months') AND date('2026-07-17');


-- =====================================================================
-- Q3. Quels départements ont le turnover le plus élevé ?
-- Taux de turnover = nb de départs (historique complet) / (effectif actif + nb de départs) du département
-- =====================================================================
WITH dep_departs AS (
    SELECT e.departement_id, COUNT(*) AS nb_departs
    FROM turnover t
    JOIN employes e ON e.id_employe = t.id_employe
    GROUP BY e.departement_id
),
dep_actifs AS (
    SELECT departement_id, COUNT(*) AS nb_actifs
    FROM employes
    WHERE date_depart IS NULL
    GROUP BY departement_id
)
SELECT
    d.nom_departement,
    COALESCE(dd.nb_departs, 0)                                   AS nb_departs,
    COALESCE(da.nb_actifs, 0)                                    AS effectif_actif,
    COALESCE(dd.nb_departs, 0) + COALESCE(da.nb_actifs, 0)       AS effectif_historique,
    ROUND(100.0 * COALESCE(dd.nb_departs, 0) /
          NULLIF(COALESCE(dd.nb_departs, 0) + COALESCE(da.nb_actifs, 0), 0), 2) AS taux_turnover_pct
FROM departements d
LEFT JOIN dep_departs dd ON dd.departement_id = d.id_departement
LEFT JOIN dep_actifs da ON da.departement_id = d.id_departement
ORDER BY taux_turnover_pct DESC;


-- =====================================================================
-- Q4. Quel est le salaire moyen par département ?
-- Calculé sur les employés actuellement actifs (masse salariale en cours).
-- =====================================================================
SELECT
    d.nom_departement,
    COUNT(e.id_employe)         AS nb_employes_actifs,
    ROUND(AVG(e.salaire), 2)    AS salaire_moyen,
    ROUND(MIN(e.salaire), 2)    AS salaire_min,
    ROUND(MAX(e.salaire), 2)    AS salaire_max
FROM departements d
JOIN employes e ON e.departement_id = d.id_departement
WHERE e.date_depart IS NULL
GROUP BY d.nom_departement
ORDER BY salaire_moyen DESC;


-- =====================================================================
-- Q5. Quels employés ont plus de 5 ans d'ancienneté ?
-- Ancienneté = (date_depart si départ, sinon date du jour 2026-07-17) - date_embauche, en années.
-- =====================================================================
SELECT
    e.id_employe,
    e.nom,
    e.prenom,
    d.nom_departement,
    e.date_embauche,
    e.date_depart,
    ROUND(
        (julianday(COALESCE(e.date_depart, '2026-07-17')) - julianday(e.date_embauche)) / 365.25
    , 2) AS anciennete_annees
FROM employes e
JOIN departements d ON d.id_departement = e.departement_id
WHERE (julianday(COALESCE(e.date_depart, '2026-07-17')) - julianday(e.date_embauche)) / 365.25 > 5
ORDER BY anciennete_annees DESC;


-- =====================================================================
-- Q6. Classement des départements par performance moyenne trimestrielle.
-- Moyenne du score sur l'ensemble des évaluations trimestrielles disponibles (2022-01 à 2024-10).
-- =====================================================================
SELECT
    d.nom_departement,
    COUNT(p.id_performance)     AS nb_evaluations,
    ROUND(AVG(p.score), 2)      AS score_moyen
FROM performances p
JOIN employes e ON e.id_employe = p.id_employe
JOIN departements d ON d.id_departement = e.departement_id
GROUP BY d.nom_departement
ORDER BY score_moyen DESC;


-- =====================================================================
-- Q7. Top 10 des meilleurs employés sur les 3 derniers trimestres.
-- Hypothèse : "3 derniers trimestres" = les 3 dernières dates d'évaluation présentes
-- dans les données (2024-04-01, 2024-07-01, 2024-10-01), la donnée s'arrêtant à 2024-10-01.
-- =====================================================================
SELECT
    e.id_employe,
    e.nom,
    e.prenom,
    d.nom_departement,
    ROUND(AVG(p.score), 2) AS score_moyen_3_derniers_trimestres
FROM performances p
JOIN employes e ON e.id_employe = p.id_employe
JOIN departements d ON d.id_departement = e.departement_id
WHERE p.date_evaluation IN ('2024-04-01', '2024-07-01', '2024-10-01')
GROUP BY e.id_employe, e.nom, e.prenom, d.nom_departement
ORDER BY score_moyen_3_derniers_trimestres DESC
LIMIT 10;


-- =====================================================================
-- Q8. Employés les moins performants et leur département.
-- Basé sur la moyenne de TOUTES leurs évaluations disponibles (vision long terme).
-- =====================================================================
SELECT
    e.id_employe,
    e.nom,
    e.prenom,
    d.nom_departement,
    ROUND(AVG(p.score), 2) AS score_moyen_historique
FROM performances p
JOIN employes e ON e.id_employe = p.id_employe
JOIN departements d ON d.id_departement = e.departement_id
GROUP BY e.id_employe, e.nom, e.prenom, d.nom_departement
ORDER BY score_moyen_historique ASC
LIMIT 10;


-- =====================================================================
-- Q9. Rétention moyenne par cohorte d'embauche.
-- Cohorte = année d'embauche. Rétention = % d'employés de la cohorte encore actifs aujourd'hui.
-- =====================================================================
SELECT
    strftime('%Y', e.date_embauche) AS cohorte_embauche,
    COUNT(*)                                            AS taille_cohorte,
    SUM(CASE WHEN e.date_depart IS NULL THEN 1 ELSE 0 END) AS nb_encore_actifs,
    ROUND(100.0 * SUM(CASE WHEN e.date_depart IS NULL THEN 1 ELSE 0 END) / COUNT(*), 2) AS taux_retention_pct
FROM employes e
GROUP BY cohorte_embauche
ORDER BY cohorte_embauche;


-- =====================================================================
-- Q10. Quels départements recrutent le plus souvent ?
-- Nombre total d'embauches enregistrées par département (historique complet).
-- =====================================================================
SELECT
    d.nom_departement,
    COUNT(e.id_employe) AS nb_embauches_total
FROM departements d
JOIN employes e ON e.departement_id = d.id_departement
GROUP BY d.nom_departement
ORDER BY nb_embauches_total DESC;


-- =====================================================================
-- Q11. Quelle proportion des départs est volontaire vs involontaire ?
-- =====================================================================
SELECT
    type_depart,
    COUNT(*) AS nb_departs,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM turnover), 2) AS proportion_pct
FROM turnover
GROUP BY type_depart
ORDER BY nb_departs DESC;


-- =====================================================================
-- Q12. Distribution des postes par ancienneté.
-- Répartition des employés par poste et par tranche d'ancienneté.
-- =====================================================================
WITH anc AS (
    SELECT
        e.id_employe,
        e.poste,
        (julianday(COALESCE(e.date_depart, '2026-07-17')) - julianday(e.date_embauche)) / 365.25 AS anciennete_annees
    FROM employes e
)
SELECT
    poste,
    CASE
        WHEN anciennete_annees < 1 THEN '< 1 an'
        WHEN anciennete_annees < 3 THEN '1-3 ans'
        WHEN anciennete_annees < 5 THEN '3-5 ans'
        ELSE '5 ans et +'
    END AS tranche_anciennete,
    COUNT(*) AS nb_employes
FROM anc
GROUP BY poste, tranche_anciennete
ORDER BY poste,
    CASE tranche_anciennete
        WHEN '< 1 an' THEN 1
        WHEN '1-3 ans' THEN 2
        WHEN '3-5 ans' THEN 3
        ELSE 4
    END;


-- =====================================================================
-- Q13. Employés n'ayant pas encore reçu de feedback cette année.
-- Hypothèse : "cette année" = 2024, dernière année couverte par les données de performance
-- (les évaluations s'arrêtent au 2024-10-01 ; il n'y a pas de données 2025/2026).
-- =====================================================================
SELECT
    e.id_employe,
    e.nom,
    e.prenom,
    d.nom_departement
FROM employes e
JOIN departements d ON d.id_departement = e.departement_id
WHERE e.id_employe NOT IN (
    SELECT id_employe FROM performances WHERE strftime('%Y', date_evaluation) = '2024'
);


-- =====================================================================
-- Q14. Segmentation des employés par niveau de performance (score moyen historique).
-- Seuils : Faible < 70 | Moyen 70-80 | Élevé > 80 (sur les percentiles observés : P10=68.75, P90=79.83)
-- =====================================================================
WITH score_emp AS (
    SELECT id_employe, AVG(score) AS score_moyen
    FROM performances
    GROUP BY id_employe
)
SELECT
    CASE
        WHEN score_moyen < 70 THEN 'Faible'
        WHEN score_moyen <= 80 THEN 'Moyen'
        ELSE 'Élevé'
    END AS categorie_performance,
    COUNT(*) AS nb_employes,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM score_emp), 2) AS proportion_pct
FROM score_emp
GROUP BY categorie_performance
ORDER BY
    CASE categorie_performance WHEN 'Faible' THEN 1 WHEN 'Moyen' THEN 2 ELSE 3 END;


-- =====================================================================
-- Q15. Tableau récapitulatif de KPIs par département et par cohorte d'embauche.
-- =====================================================================
WITH score_emp AS (
    SELECT id_employe, AVG(score) AS score_moyen
    FROM performances
    GROUP BY id_employe
)
SELECT
    d.nom_departement,
    strftime('%Y', e.date_embauche)                                          AS cohorte_embauche,
    COUNT(e.id_employe)                                                      AS effectif_cohorte,
    SUM(CASE WHEN e.date_depart IS NULL THEN 1 ELSE 0 END)                    AS actifs,
    SUM(CASE WHEN e.date_depart IS NOT NULL THEN 1 ELSE 0 END)                AS partis,
    ROUND(100.0 * SUM(CASE WHEN e.date_depart IS NULL THEN 1 ELSE 0 END) / COUNT(*), 2) AS taux_retention_pct,
    ROUND(AVG(e.salaire), 2)                                                 AS salaire_moyen,
    ROUND(AVG(se.score_moyen), 2)                                            AS score_perf_moyen
FROM employes e
JOIN departements d ON d.id_departement = e.departement_id
LEFT JOIN score_emp se ON se.id_employe = e.id_employe
GROUP BY d.nom_departement, cohorte_embauche
ORDER BY d.nom_departement, cohorte_embauche;
