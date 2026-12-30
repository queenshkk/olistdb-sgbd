CREATE DATABASE LINK Vers_HRREST2
CONNECT TO HRREST2 IDENTIFIED BY "oracle"
USING '(DESCRIPTION=
    (ADDRESS=(PROTOCOL=TCP)(HOST=10.0.2.15)(PORT=1521))
    (CONNECT_DATA=(SERVICE_NAME=freepdb1))
)';

SELECT DB_LINK, USERNAME
FROM USER_DB_LINKS;

SELECT username
FROM user_users@Vers_HRREST2;

INSERT INTO Localite@Vers_HRREST2
SELECT * FROM Localite;

INSERT INTO Client@Vers_HRREST2
SELECT * FROM Client;

INSERT INTO Produit@Vers_HRREST2
SELECT * FROM Produit;

COMMIT;

SELECT COUNT(*) FROM Localite@Vers_HRREST2;
-- 15021

SELECT COUNT(*) FROM Client@Vers_HRREST2;
-- 94279

SELECT COUNT(*) FROM Produit@Vers_HRREST2;
-- 32176

INSERT INTO Vendeur@Vers_HRREST2 (IdVendeur, CodePostal)
SELECT IdVendeur, CodePostal
FROM Vendeur
WHERE CodePostal BETWEEN '20000' AND '99999';

INSERT INTO Commande@Vers_HRREST2 (IdCommande, IdClient, IdVendeur, Statut, DateAchat, Ticket)
SELECT c.IdCommande, c.IdClient, c.IdVendeur, c.Statut, c.DateAchat, c.Ticket
FROM Commande c
JOIN Vendeur v ON c.IdVendeur = v.IdVendeur
WHERE v.CodePostal BETWEEN '20000' AND '99999';

INSERT INTO Ligne_Commande@Vers_HRREST2
SELECT l.*
FROM Ligne_Commande l
JOIN Commande c ON l.IdCommande = c.IdCommande
JOIN Vendeur v ON c.IdVendeur = v.IdVendeur
WHERE v.CodePostal BETWEEN '20000' AND '99999';

COMMIT;

SELECT COUNT(*)
FROM Vendeur
WHERE CodePostal BETWEEN '20000' AND '99999'
AND IdVendeur NOT IN
    (SELECT IdVendeur FROM Vendeur@Vers_HRREST2);
-- 0

SELECT COUNT(*)
FROM Commande c
JOIN Vendeur v ON c.IdVendeur = v.IdVendeur
WHERE v.CodePostal BETWEEN '20000' AND '99999'
AND c.IdCommande NOT IN
    (SELECT IdCommande FROM Commande@Vers_HRREST2);
-- 0

SELECT COUNT(*)
FROM Ligne_Commande l
JOIN Commande c ON l.IdCommande = c.IdCommande
JOIN Vendeur v ON c.IdVendeur = v.IdVendeur
WHERE v.CodePostal BETWEEN '20000' AND '99999'
AND (l.IdCommande, l.Rang) NOT IN
    (SELECT IdCommande, Rang FROM Ligne_Commande@Vers_HRREST2);
-- 0

DELETE FROM Ligne_Commande
WHERE IdCommande IN
(
    SELECT c.IdCommande
    FROM Commande c
    JOIN Vendeur v ON c.IdVendeur = v.IdVendeur
    WHERE v.CodePostal BETWEEN '20000' AND '99999'
);

DELETE FROM Commande
WHERE IdVendeur IN
(
    SELECT IdVendeur
    FROM Vendeur
    WHERE CodePostal BETWEEN '20000' AND '99999'
);

DELETE FROM Vendeur
WHERE CodePostal BETWEEN '20000' AND '99999';

COMMIT;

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


-- Resultats obtenus :
-- Vendeur          1808     1270
-- Commande        68483    28905
-- Ligne_Commande  70220    29426

-- Analyse du desequilibre :
-- HRREST  : 70,32 % des commandes.
-- HRREST2 : 29,68 % des commandes.

-- Difference : 39578 commandes.
-- Ecart : 40,64 points de pourcentage.

-- La repartition geographique des vendeurs ne permet donc pas une fragmentation equilibree.