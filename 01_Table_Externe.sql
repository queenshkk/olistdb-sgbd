CREATE TABLE ventes_olist_ext
(
    IdCommande        NUMBER,
    IdClient          NUMBER,
    CodePostalClient  VARCHAR2(5),
    VilleClient       VARCHAR2(150),
    EtatClient        VARCHAR2(2),
    IdVendeur         NUMBER,
    CodePostalVendeur VARCHAR2(5),
    VilleVendeur      VARCHAR2(150),
    EtatVendeur       VARCHAR2(2),
    Articles          VARCHAR2(4000),
    Statut            VARCHAR2(50),
    DateAchat         DATE,
    URLTicket         VARCHAR2(1000)
)
ORGANIZATION EXTERNAL
(
    TYPE ORACLE_LOADER
    DEFAULT DIRECTORY SGBD
    ACCESS PARAMETERS
    (
        RECORDS DELIMITED BY NEWLINE
        CHARACTERSET "AL32UTF8"
        FIELDS TERMINATED BY ';'
        MISSING FIELD VALUES ARE NULL
        (
            IdCommande        INTEGER EXTERNAL(20),
            IdClient          INTEGER EXTERNAL(20),
            CodePostalClient  CHAR(5),
            VilleClient       CHAR(150),
            EtatClient        CHAR(2),
            IdVendeur         INTEGER EXTERNAL(20),
            CodePostalVendeur CHAR(5),
            VilleVendeur      CHAR(150),
            EtatVendeur       CHAR(2),
            Articles          CHAR(4000),
            Statut            CHAR(50),
            DateAchat         CHAR(19)
                DATE_FORMAT DATE MASK "DD/MM/YYYY HH24:MI:SS",
            URLTicket         CHAR(1000)
        )
    )
    LOCATION ('ventes_olist.txt')
)
REJECT LIMIT UNLIMITED;

SELECT COUNT(*) FROM ventes_olist_ext;
-- Résultat : 97 388 

SELECT *
FROM ventes_olist_ext
WHERE ROWNUM <= 5;
