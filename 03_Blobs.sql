SELECT COUNT(*) AS NbCommandes,
       COUNT(DBMS_LOB.GETLENGTH(Ticket)) AS NbTickets,
       MIN(DBMS_LOB.GETLENGTH(Ticket)) AS TailleMin,
       MAX(DBMS_LOB.GETLENGTH(Ticket)) AS TailleMax
FROM Commande;

-- Resultats :
-- NbCommandes : 97388
-- NbTickets   : 97388
-- TailleMin   : 3467
-- TailleMax   : 3467