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