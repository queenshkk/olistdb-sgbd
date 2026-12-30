SELECT DBMS_LOB.FILEEXISTS(
    BFILENAME('SGBD', 'ticket.jpg')
) AS FichierExiste
FROM dual;
-- 1

SELECT COUNT(*) AS NbCommandes,
       COUNT(*) * 3467 AS TailleTotaleOctets
FROM Commande;
-- Taille d'une image : 3467 octets
-- Nombre de commandes : 97388
-- Taille totale : 337644196 octets
-- Environ 322 Mio hors surcout de stockage Oracle


DECLARE
    v_fichier BFILE;
    v_image BLOB;
BEGIN
    v_fichier := BFILENAME('SGBD', 'ticket.jpg');

    DBMS_LOB.CREATETEMPORARY(v_image, TRUE);

    DBMS_LOB.FILEOPEN(v_fichier, DBMS_LOB.FILE_READONLY);

    DBMS_LOB.LOADFROMFILE(
        v_image,
        v_fichier,
        DBMS_LOB.GETLENGTH(v_fichier)
    );

    DBMS_LOB.FILECLOSE(v_fichier);

    UPDATE Commande
    SET Ticket = v_image;

    DBMS_LOB.FREETEMPORARY(v_image);

    COMMIT;
END;
/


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

-- Calcul de l'espace de stockage des images
-- 97388 * 3467 = 337644196 octets
-- Environ 322 Mio