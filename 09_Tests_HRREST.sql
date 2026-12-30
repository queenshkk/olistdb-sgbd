SELECT COUNT(*) FROM ventes_olist_ext;
-- 97 388 

SELECT COUNT(*) FROM LOCALITE;
-- 1502 --
SELECT COUNT(*) FROM Localite@Vers_HRREST2;
-- 15021

SELECT COUNT(*) FROM CLIENT;
-- 94279
SELECT COUNT(*) FROM Client@Vers_HRREST2;
-- 94279

SELECT COUNT(*) FROM PRODUIT;
-- 32176
SELECT COUNT(*) FROM Produit@Vers_HRREST2;
-- 32176

SELECT 'Vendeur' AS TableName,
       (SELECT COUNT(*) FROM Vendeur) AS Fragment1,
       (SELECT COUNT(*) FROM Vendeur@Vers_HRREST2) AS Fragment2
FROM dual
UNION ALL
SELECT 'Commande',
       (SELECT COUNT(*) FROM Commande),
       (SELECT COUNT(*) FROM Commande@Vers_HRREST2)
FROM dual
UNION ALL
SELECT 'Ligne_Commande',
       (SELECT COUNT(*) FROM Ligne_Commande),
       (SELECT COUNT(*) FROM Ligne_Commande@Vers_HRREST2)
FROM dual;
-- Vendeur          1808     1270
-- Commande        68483    28905
-- Ligne_Commande  70220    29426

SELECT COUNT(*) FROM V_Vendeurs_Globaux;
-- 3078
SELECT COUNT(*) FROM V_Commandes_Globales;
-- 97388
SELECT COUNT(*) FROM V_Lignes_Globales;
-- 99646

SELECT COUNT(*)
FROM Vendeur v1
JOIN Vendeur@Vers_HRREST2 v2 ON v1.IdVendeur = v2.IdVendeur;
-- 0

SELECT COUNT(*)
FROM Commande c1
JOIN Commande@Vers_HRREST2 c2 ON c1.IdCommande = c2.IdCommande;
-- 0

SELECT COUNT(*)
FROM Ligne_Commande l1
JOIN Ligne_Commande@Vers_HRREST2 l2 ON l1.IdCommande = l2.IdCommande
    AND l1.Rang = l2.Rang;
-- 0

SELECT COUNT(*) AS NbCommandes,
       COUNT(DBMS_LOB.GETLENGTH(Ticket)) AS NbTickets,
       MIN(DBMS_LOB.GETLENGTH(Ticket)) AS TailleMin,
       MAX(DBMS_LOB.GETLENGTH(Ticket)) AS TailleMax
FROM Commande;
-- 68483  68483  3467  3467

SELECT DBMS_LOB.GETLENGTH(GetTicket(1))
FROM dual;
-- 3467

SELECT DISTINCT IdClient
FROM Commande
INTERSECT
SELECT DISTINCT IdClient
FROM Commande@Vers_HRREST2;

SELECT *
FROM V_Vendeurs_Globaux
WHERE IdVendeur = 1;

SELECT *
FROM Localite
WHERE CodePostal IN ('37580', '01310');

SELECT COUNT(*)
FROM V_Commandes_Globales
WHERE IdVendeur = 1;
-- 243

SELECT COUNT(*)
FROM Statistiques_Journalieres@Vers_HRREST3;

SELECT COUNT(DISTINCT c.IdCommande) AS NbCommandes,
       SUM(l.PrixUnitaire * l.Quantite) AS ChiffreAffaires,
       SUM(l.FraisPortUnitaire * l.Quantite) AS TotalFraisPort
FROM V_Commandes_Globales c
JOIN V_Lignes_Globales l
    ON c.IdCommande = l.IdCommande
WHERE TRUNC(c.DateAchat) = DATE '2017-11-24'
AND c.Statut NOT IN ('annul�e', 'indisponible');
-- 1157	149652,33	25439,54

SELECT Job_Name, Enabled, State, Repeat_Interval, Next_Run_Date
FROM User_Scheduler_Jobs
WHERE Job_Name = 'JOB_STATISTIQUES';
-- JOB_STATISTIQUES	TRUE	SCHEDULED	FREQ=DAILY; BYHOUR=3; BYMINUTE=0; BYSECOND=0	30/12/26 03:00:00,136698000 GMT

SELECT Job_Name, Status, Actual_Start_Date, Run_Duration, Error#
FROM User_Scheduler_Job_Run_Details
WHERE Job_Name = 'JOB_STATISTIQUES'
ORDER BY Log_Date DESC;
-- JOB_STATISTIQUES	SUCCEEDED	29/12/26 23:53:47,080175000 GMT	+00 00:00:02.000000	0

-- Resultat du test : SUCCEEDED
-- Duree : 2 secondes
-- Erreur : 0

-- BEGIN
--     AlimenterEntrepot;
-- END;
-- /

-- BEGIN
--     DBMS_SCHEDULER.RUN_JOB(
--         job_name => 'JOB_STATISTIQUES',
--         use_current_session => FALSE
--     );
-- END;
-- /
