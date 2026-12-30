CREATE TABLE Statistiques_Journalieres
(
    Jour DATE,
    NbCommandes NUMBER NOT NULL,
    ChiffreAffaires NUMBER(15,2) NOT NULL,
    TotalFraisPort NUMBER(15,2) NOT NULL,

    CONSTRAINT PK_Statistiques PRIMARY KEY (Jour),
    CONSTRAINT CK_Stats_Nb CHECK (NbCommandes >= 0),
    CONSTRAINT CK_Stats_CA CHECK (ChiffreAffaires >= 0),
    CONSTRAINT CK_Stats_Port CHECK (TotalFraisPort >= 0)
);