CREATE OR REPLACE VIEW V_Commandes_Globales AS
SELECT IdCommande, IdClient, IdVendeur, Statut, DateAchat
FROM Commande
UNION ALL
SELECT IdCommande, IdClient, IdVendeur, Statut, DateAchat
FROM Commande@Vers_HRREST2;

CREATE OR REPLACE VIEW V_Vendeurs_Globaux AS
SELECT * FROM Vendeur
UNION ALL
SELECT * FROM Vendeur@Vers_HRREST2;

CREATE OR REPLACE VIEW V_Lignes_Globales AS
SELECT * FROM Ligne_Commande
UNION ALL
SELECT * FROM Ligne_Commande@Vers_HRREST2;

BEGIN
    ORDS.DEFINE_MODULE(
        p_module_name => 'recherche',
        p_base_path   => '/recherche/',
        p_status      => 'PUBLISHED'
    );

    ORDS.DEFINE_TEMPLATE(
        p_module_name => 'recherche',
        p_pattern     => 'client/:id'
    );

    ORDS.DEFINE_HANDLER(
        p_module_name => 'recherche',
        p_pattern     => 'client/:id',
        p_method      => 'GET',
        p_source_type => ORDS.source_type_collection_feed,
        p_source      => '
            SELECT c.IdCommande, c.DateAchat, c.Statut,
                   SUM((l.PrixUnitaire + l.FraisPortUnitaire)
                       * l.Quantite) AS MontantTotal
            FROM Commande c
            JOIN Ligne_Commande l
                ON c.IdCommande = l.IdCommande
            WHERE c.IdClient = :id
            GROUP BY c.IdCommande, c.DateAchat, c.Statut

            UNION ALL

            SELECT c.IdCommande, c.DateAchat, c.Statut,
                   SUM((l.PrixUnitaire + l.FraisPortUnitaire)
                       * l.Quantite) AS MontantTotal
            FROM Commande@Vers_HRREST2 c
            JOIN Ligne_Commande@Vers_HRREST2 l
                ON c.IdCommande = l.IdCommande
            WHERE c.IdClient = :id
            GROUP BY c.IdCommande, c.DateAchat, c.Statut

            ORDER BY DateAchat',
        p_items_per_page => 0
    );

    COMMIT;
END;
/

CREATE OR REPLACE FUNCTION GetTicket
(
    p_IdCommande NUMBER
)
RETURN BLOB
IS
    v_Ticket BLOB;
BEGIN
    SELECT Ticket INTO v_Ticket
    FROM Commande
    WHERE IdCommande = p_IdCommande;

    RETURN v_Ticket;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        SELECT Ticket INTO v_Ticket
        FROM Commande@Vers_HRREST2
        WHERE IdCommande = p_IdCommande;

        RETURN v_Ticket;
END;
/

BEGIN
    ORDS.DEFINE_MODULE(
        p_module_name => 'commande',
        p_base_path   => '/commande/',
        p_status      => 'PUBLISHED'
    );

    ORDS.DEFINE_TEMPLATE(
        p_module_name => 'commande',
        p_pattern     => ':id'
    );

    ORDS.DEFINE_HANDLER(
        p_module_name => 'commande',
        p_pattern     => ':id',
        p_method      => 'GET',
        p_source_type => ORDS.source_type_collection_item,
        p_source      => '
            SELECT c.IdCommande, c.DateAchat, c.Statut,
                   cl.IdClient,
                   lc.CodePostal AS CodePostalClient,
                   lc.Ville AS VilleClient,
                   lc.Etat AS EtatClient,
                   v.IdVendeur,
                   lv.CodePostal AS CodePostalVendeur,
                   lv.Ville AS VilleVendeur,
                   lv.Etat AS EtatVendeur,

                   (SELECT SUM((l.PrixUnitaire
                           + l.FraisPortUnitaire) * l.Quantite)
                    FROM V_Lignes_Globales l
                    WHERE l.IdCommande = c.IdCommande)
                    AS MontantTotal,

                   (SELECT JSON_ARRAYAGG(
                       JSON_OBJECT(
                           ''IdProduit'' VALUE l.IdProduit,
                           ''Categorie'' VALUE p.Categorie,
                           ''PrixUnitaire'' VALUE l.PrixUnitaire,
                           ''Quantite'' VALUE l.Quantite,
                           ''FraisPortUnitaire'' VALUE l.FraisPortUnitaire
                       ) ORDER BY l.Rang RETURNING CLOB)
                    FROM V_Lignes_Globales l
                    JOIN Produit p ON l.IdProduit = p.IdProduit
                    WHERE l.IdCommande = c.IdCommande)
                    AS "{}articles",

                   GetTicket(c.IdCommande) AS Ticket

            FROM V_Commandes_Globales c
            JOIN Client cl ON c.IdClient = cl.IdClient
            JOIN Localite lc ON cl.CodePostal = lc.CodePostal
            JOIN V_Vendeurs_Globaux v ON c.IdVendeur = v.IdVendeur
            JOIN Localite lv ON v.CodePostal = lv.CodePostal
            WHERE c.IdCommande = :id'
    );

    COMMIT;
END;
/

CREATE OR REPLACE PROCEDURE ModifierVendeur
(
    p_IdVendeur NUMBER,
    p_CodePostal VARCHAR2
)
IS
    v_AncienCode VARCHAR2(5);
    v_Nb NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_Nb
    FROM Localite
    WHERE CodePostal = p_CodePostal;

    IF v_Nb = 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Code postal inexistant');
    END IF;

    SELECT CodePostal INTO v_AncienCode
    FROM V_Vendeurs_Globaux
    WHERE IdVendeur = p_IdVendeur;

    IF v_AncienCode < '20000' AND p_CodePostal < '20000' THEN
        UPDATE Vendeur
        SET CodePostal = p_CodePostal
        WHERE IdVendeur = p_IdVendeur;
    ELSIF v_AncienCode >= '20000' AND p_CodePostal >= '20000' THEN
        UPDATE Vendeur@Vers_HRREST2
        SET CodePostal = p_CodePostal
        WHERE IdVendeur = p_IdVendeur;

    ELSIF v_AncienCode >= '20000' AND p_CodePostal < '20000' THEN
    INSERT INTO Vendeur (IdVendeur, CodePostal)
    VALUES (p_IdVendeur, p_CodePostal);

    INSERT INTO Commande
    SELECT *
    FROM Commande@Vers_HRREST2
    WHERE IdVendeur = p_IdVendeur;

    INSERT INTO Ligne_Commande
    SELECT l.*
    FROM Ligne_Commande@Vers_HRREST2 l
    JOIN Commande@Vers_HRREST2 c ON l.IdCommande = c.IdCommande
    WHERE c.IdVendeur = p_IdVendeur;

    DELETE FROM Ligne_Commande@Vers_HRREST2
    WHERE IdCommande IN (
        SELECT IdCommande
        FROM Commande@Vers_HRREST2
        WHERE IdVendeur = p_IdVendeur
    );

    DELETE FROM Commande@Vers_HRREST2
    WHERE IdVendeur = p_IdVendeur;

    DELETE FROM Vendeur@Vers_HRREST2
    WHERE IdVendeur = p_IdVendeur;
ELSE
    INSERT INTO Vendeur@Vers_HRREST2 (IdVendeur, CodePostal)
    VALUES (p_IdVendeur, p_CodePostal);

    INSERT INTO Commande@Vers_HRREST2
    SELECT *
    FROM Commande
    WHERE IdVendeur = p_IdVendeur;

    INSERT INTO Ligne_Commande@Vers_HRREST2
    SELECT l.*
    FROM Ligne_Commande l
    JOIN Commande c ON l.IdCommande = c.IdCommande
    WHERE c.IdVendeur = p_IdVendeur;

    DELETE FROM Ligne_Commande
    WHERE IdCommande IN (
        SELECT IdCommande
        FROM Commande
        WHERE IdVendeur = p_IdVendeur
    );

    DELETE FROM Commande
    WHERE IdVendeur = p_IdVendeur;

    DELETE FROM Vendeur
    WHERE IdVendeur = p_IdVendeur;

    END IF;
    
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END;
/

BEGIN
    ORDS.DEFINE_MODULE(
        p_module_name => 'vendeur',
        p_base_path   => '/vendeur/',
        p_status      => 'PUBLISHED'
    );

    ORDS.DEFINE_TEMPLATE(
        p_module_name => 'vendeur',
        p_pattern     => 'modifier'
    );

    ORDS.DEFINE_HANDLER(
        p_module_name => 'vendeur',
        p_pattern     => 'modifier',
        p_method      => 'POST',
        p_source_type => ORDS.source_type_plsql,
        p_source      => '
DECLARE
    v_Id NUMBER;
    v_CodePostal VARCHAR2(100);
    v_Ville VARCHAR2(150);
    v_Etat VARCHAR2(2);
BEGIN
    apex_json.parse(:body_text);

    v_Id := apex_json.get_number(''IdVendeur'');
    v_CodePostal := apex_json.get_varchar2(''CodePostal'');

    ModifierVendeur(v_Id, v_CodePostal);

    SELECT Ville, Etat INTO v_Ville, v_Etat
    FROM Localite
    WHERE CodePostal = v_CodePostal;

    :status_code := 200;

    apex_json.open_object;
    apex_json.write(''IdVendeur'', v_Id);
    apex_json.write(''CodePostal'', v_CodePostal);
    apex_json.write(''Ville'', v_Ville);
    apex_json.write(''Etat'', v_Etat);
    apex_json.close_object;

EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -20001 THEN
            :status_code := 400;
        ELSIF SQLCODE = 100 THEN
            :status_code := 404;
        ELSE
            :status_code := 500;
        END IF;

        apex_json.open_object;
        apex_json.write(''Erreur'', SQLERRM);
        apex_json.close_object;
END;'
    );

    COMMIT;
END;
/

-- http://localhost:8080/ords/hrrest/recherche/client/1
-- http://localhost:8080/ords/hrrest/commande/1
-- http://localhost:8080/ords/hrrest/vendeur/modifier
