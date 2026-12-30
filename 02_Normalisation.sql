SET DEFINE OFF;

CREATE OR REPLACE VIEW V_ARTICLES AS
SELECT v.IdCommande,
       a.rang,
       TO_NUMBER(REGEXP_SUBSTR(a.article, '[^.]+', 1, 1)) AS IdProduit,
       REGEXP_SUBSTR(a.article, '[^.]+', 1, 2) AS Categorie,
       TO_NUMBER(REGEXP_SUBSTR(a.article, '[^.]+', 1, 3),
                 '99999990D99', 'NLS_NUMERIC_CHARACTERS='',.''') AS PrixUnitaire,
       TO_NUMBER(REGEXP_SUBSTR(a.article, '[^.]+', 1, 4)) AS Quantite,
       TO_NUMBER(REGEXP_SUBSTR(a.article, '[^.]+', 1, 5),
                 '99999990D99', 'NLS_NUMERIC_CHARACTERS='',.''') AS FraisPortUnitaire
FROM ventes_olist_ext v,
     LATERAL (
         SELECT LEVEL AS rang,
                REGEXP_SUBSTR(v.Articles, '[^&]+', 1, LEVEL)
                    AS article
         FROM dual
         CONNECT BY LEVEL <= REGEXP_COUNT(v.Articles, '&') + 1) a;


CREATE TABLE Localite
(
    CodePostal VARCHAR2(5),
    Ville VARCHAR2(150) NOT NULL,
    Etat VARCHAR2(2) NOT NULL,

    CONSTRAINT PK_Localite PRIMARY KEY (CodePostal),
    CONSTRAINT CK_Localite_CodePostal
        CHECK (REGEXP_LIKE(CodePostal, '^[0-9]{5}$')),
    CONSTRAINT CK_Localite_Etat
        CHECK (REGEXP_LIKE(Etat, '^[A-Z]{2}$'))
);


CREATE TABLE Client
(
    IdClient NUMBER,
    CodePostal VARCHAR2(5) NOT NULL,

    CONSTRAINT PK_Client PRIMARY KEY (IdClient),
    CONSTRAINT FK_Client_Localite
        FOREIGN KEY (CodePostal) REFERENCES Localite (CodePostal),
    CONSTRAINT CK_Client_Id CHECK (IdClient > 0)
);

CREATE TABLE Vendeur
(
    IdVendeur NUMBER,
    CodePostal VARCHAR2(5) NOT NULL,

    CONSTRAINT PK_Vendeur PRIMARY KEY (IdVendeur),
    CONSTRAINT FK_Vendeur_Localite
        FOREIGN KEY (CodePostal) REFERENCES Localite (CodePostal),
    CONSTRAINT CK_Vendeur_Id CHECK (IdVendeur > 0)
);

CREATE TABLE Produit
(
    IdProduit NUMBER,
    Categorie VARCHAR2(150) NOT NULL,

    CONSTRAINT PK_Produit PRIMARY KEY (IdProduit),
    CONSTRAINT CK_Produit_Id CHECK (IdProduit > 0)
);

CREATE TABLE Commande
(
    IdCommande NUMBER,
    IdClient NUMBER NOT NULL,
    IdVendeur NUMBER NOT NULL,
    Statut VARCHAR2(50) NOT NULL,
    DateAchat DATE NOT NULL,
    Ticket BLOB,

    CONSTRAINT PK_Commande PRIMARY KEY (IdCommande),
    CONSTRAINT FK_Commande_Client
        FOREIGN KEY (IdClient)REFERENCES Client (IdClient),
    CONSTRAINT FK_Commande_Vendeur
        FOREIGN KEY (IdVendeur)REFERENCES Vendeur (IdVendeur),
    CONSTRAINT CK_Commande_Id CHECK (IdCommande > 0)
);

CREATE TABLE Ligne_Commande
(
    IdCommande NUMBER,
    Rang NUMBER,
    IdProduit NUMBER NOT NULL,
    PrixUnitaire NUMBER(10,2) NOT NULL,
    Quantite NUMBER NOT NULL,
    FraisPortUnitaire NUMBER(10,2) NOT NULL,

    CONSTRAINT PK_Ligne_Commande PRIMARY KEY (IdCommande, Rang),
    CONSTRAINT FK_Ligne_Commande_Commande
        FOREIGN KEY (IdCommande) REFERENCES Commande (IdCommande),
    CONSTRAINT FK_Ligne_Commande_Produit
        FOREIGN KEY (IdProduit) REFERENCES Produit (IdProduit),

    CONSTRAINT CK_Ligne_Rang CHECK (Rang > 0),
    CONSTRAINT CK_Ligne_Prix CHECK (PrixUnitaire >= 0),
    CONSTRAINT CK_Ligne_Quantite CHECK (Quantite > 0 AND Quantite = TRUNC(Quantite)),
    CONSTRAINT CK_Ligne_FraisPort CHECK (FraisPortUnitaire >= 0)
);

INSERT INTO Localite (CodePostal, Ville, Etat)
SELECT CodePostalClient, VilleClient, EtatClient
FROM ventes_olist_ext
UNION
SELECT CodePostalVendeur, VilleVendeur, EtatVendeur
FROM ventes_olist_ext;

INSERT INTO Client (IdClient, CodePostal)
SELECT DISTINCT IdClient, CodePostalClient
FROM ventes_olist_ext;

INSERT INTO Vendeur (IdVendeur, CodePostal)
SELECT DISTINCT IdVendeur, CodePostalVendeur
FROM ventes_olist_ext;

INSERT INTO Produit (IdProduit, Categorie)
SELECT DISTINCT IdProduit, Categorie
FROM V_ARTICLES;

INSERT INTO Commande(IdCommande, IdClient, IdVendeur, Statut, DateAchat)
SELECT IdCommande, IdClient, IdVendeur, Statut, DateAchat
FROM ventes_olist_ext;

INSERT INTO Ligne_Commande (IdCommande, Rang, IdProduit,PrixUnitaire, Quantite, FraisPortUnitaire)
SELECT IdCommande, Rang, IdProduit, PrixUnitaire, Quantite, FraisPortUnitaire
FROM V_ARTICLES;

COMMIT;

CREATE INDEX IDX_Client_CodePostal
ON Client (CodePostal);

CREATE INDEX IDX_Vendeur_CodePostal
ON Vendeur (CodePostal);

CREATE INDEX IDX_Commande_Client
ON Commande (IdClient);

CREATE INDEX IDX_Commande_Vendeur
ON Commande (IdVendeur);

CREATE INDEX IDX_Ligne_Produit
ON Ligne_Commande (IdProduit);


SELECT COUNT(*) FROM LOCALITE;
-- 15021 --

SELECT COUNT(*) FROM CLIENT;
-- 94279

SELECT COUNT(*)
FROM VENDEUR;
-- 3078
  
SELECT COUNT(*) FROM PRODUIT;
-- 32176

SELECT COUNT(*) FROM COMMANDE;
-- 97388

SELECT COUNT(*) FROM Ligne_Commande;
-- 99646

SELECT index_name, table_name
FROM user_indexes
WHERE table_name IN (
    'CLIENT',
    'VENDEUR',
    'COMMANDE',
    'ARTICLE_COMMANDE'
)
ORDER BY table_name, index_name;

SELECT Table_Name, Constraint_Name, Constraint_Type, Status
FROM User_Constraints
WHERE Table_Name IN (
    'LOCALITE',
    'CLIENT',
    'VENDEUR',
    'PRODUIT',
    'COMMANDE',
    'LIGNE_COMMANDE'
)
ORDER BY Table_Name, Constraint_Type;