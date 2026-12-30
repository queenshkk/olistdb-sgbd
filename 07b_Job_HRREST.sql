CREATE DATABASE LINK Vers_HRREST3
CONNECT TO HRREST3 IDENTIFIED BY "oracle"
USING '(DESCRIPTION=
    (ADDRESS=(PROTOCOL=TCP)(HOST=10.0.2.15)(PORT=1521))
    (CONNECT_DATA=(SERVICE_NAME=freepdb1))
)';

CREATE TABLE Parametres_Rejeu
(
    Id NUMBER,
    DateOrigine DATE NOT NULL,
    DateDebutRejeu DATE NOT NULL,

    CONSTRAINT PK_Rejeu PRIMARY KEY (Id),
    CONSTRAINT CK_Rejeu_Id CHECK (Id = 1)
);

INSERT INTO Parametres_Rejeu
VALUES (1, DATE '2017-11-25', SYSDATE);

COMMIT;

SELECT DateOrigine,
       DateDebutRejeu,
       DateOrigine + (SYSDATE - DateDebutRejeu) AS DateSimulee,
       TRUNC(DateOrigine + (SYSDATE - DateDebutRejeu)) - 1 AS JourATraiter
FROM Parametres_Rejeu;
-- 25/11/17	29/12/26	25/11/17	24/11/17

CREATE OR REPLACE PROCEDURE AlimenterEntrepot
IS
    v_Jour DATE;
    v_NbCommandes NUMBER;
    v_CA NUMBER;
    v_FraisPort NUMBER;
BEGIN
    SELECT TRUNC(DateOrigine + (SYSDATE - DateDebutRejeu)) - 1
    INTO v_Jour
    FROM Parametres_Rejeu
    WHERE Id = 1;

    SELECT COUNT(DISTINCT c.IdCommande),
           NVL(SUM(l.PrixUnitaire * l.Quantite), 0),
           NVL(SUM(l.FraisPortUnitaire * l.Quantite), 0)
    INTO v_NbCommandes, v_CA, v_FraisPort
    FROM V_Commandes_Globales c
    JOIN V_Lignes_Globales l ON c.IdCommande = l.IdCommande
    WHERE TRUNC(c.DateAchat) = v_Jour
    AND c.Statut NOT IN ('annul�e', 'indisponible');

    DELETE FROM Statistiques_Journalieres@Vers_HRREST3
    WHERE Jour = v_Jour;

    INSERT INTO Statistiques_Journalieres@Vers_HRREST3
    VALUES (v_Jour, v_NbCommandes, v_CA, v_FraisPort);

    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END;
/

BEGIN
    DBMS_SCHEDULER.CREATE_JOB(
        job_name => 'JOB_STATISTIQUES',
        job_type => 'STORED_PROCEDURE',
        job_action => 'AlimenterEntrepot',
        start_date => SYSTIMESTAMP,
        repeat_interval => 'FREQ=DAILY; BYHOUR=3; BYMINUTE=0; BYSECOND=0',
        auto_drop => FALSE,
        comments => 'Alimentation quotidienne du Data Warehouse',
        enabled => TRUE
    );
END;
/

SELECT Job_Name, Enabled, State,
       Repeat_Interval, Next_Run_Date
FROM User_Scheduler_Jobs
WHERE Job_Name = 'JOB_STATISTIQUES';
-- JOB_STATISTIQUES	TRUE	SCHEDULED	FREQ=DAILY; BYHOUR=3; BYMINUTE=0; BYSECOND=0	30/12/26 03:00:00,136698000 GMT
