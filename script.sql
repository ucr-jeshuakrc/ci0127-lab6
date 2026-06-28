-- 1

CREATE DATABASE c06447;
GO
USE c06447;
GO

-- 2
CREATE TABLE Jugador (
    Id UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
    Nombre VARCHAR(30) NOT NULL,
    Apellido VARCHAR(30) NOT NULL,
    FechaNacimiento DATE NOT NULL,
    Estatura DECIMAL(3, 2) NOT NULL,
    Nacionalidad VARCHAR(30) NOT NULL
)

CREATE TABLE EstadisticasPorJugador (
    IdJugador UNIQUEIDENTIFIER,
    Ano INT NOT NULL,
    PartidosJugados TINYINT NOT NULL,
    PartidosGanados TINYINT NOT NULL,
    TorneosJugados TINYINT NOT NULL,
    TorneosGanados TINYINT NOT NULL,
    PuntosAcumulados SMALLINT NOT NULL,
    PRIMARY KEY (IdJugador, Ano),
    FOREIGN KEY (IdJugador) REFERENCES Jugador(Id)
)

GO

-- 3

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @j1 UNIQUEIDENTIFIER;
    DECLARE @j2 UNIQUEIDENTIFIER;
    DECLARE @j3 UNIQUEIDENTIFIER;
    DECLARE @JugadoresInsertados TABLE (
        Id UNIQUEIDENTIFIER,
        Nombre VARCHAR(30),
        Apellido VARCHAR(30)
    );

    INSERT INTO Jugador (Nombre, Apellido, FechaNacimiento, Estatura, Nacionalidad)
    OUTPUT INSERTED.Id, INSERTED.Nombre, INSERTED.Apellido
    INTO @JugadoresInsertados (Id, Nombre, Apellido)
    VALUES
    ('Cristiano', 'Ronaldo', '1985-02-06', 1.87, 'Portugal'),
    ('Leonel', 'Messi', '1987-06-24', 1.70, 'Argentina'),
    ('Kylian', 'Mbappe', '1998-12-20', 1.78, 'Francia');

    SELECT @j1 = Id FROM @JugadoresInsertados WHERE Nombre = 'Cristiano' AND Apellido = 'Ronaldo';
    SELECT @j2 = Id FROM @JugadoresInsertados WHERE Nombre = 'Leonel' AND Apellido = 'Messi';
    SELECT @j3 = Id FROM @JugadoresInsertados WHERE Nombre = 'Kylian' AND Apellido = 'Mbappe';

    INSERT INTO EstadisticasPorJugador VALUES(@j1, 2022, 30,14,9,3,8500);
    INSERT INTO EstadisticasPorJugador VALUES(@j2, 2022, 35,13,9,3,8000);
    INSERT INTO EstadisticasPorJugador VALUES(@j3, 2022, 33,16,10,4,8700);
    INSERT INTO EstadisticasPorJugador VALUES(@j1, 2023, 50,40,10,7,8500);
    INSERT INTO EstadisticasPorJugador VALUES(@j2, 2023, 45,41,8,7,8000);
    INSERT INTO EstadisticasPorJugador VALUES(@j3, 2023, 50,48,10,9,8700);

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    ROLLBACK TRANSACTION;
    THROW;
END CATCH;

GO

-- 4

USE master
GO

SELECT IS_READ_COMMITTED_SNAPSHOT_ON FROM SYS. DATABASES WHERE NAME= 'c06447'
GO

USE c06447
GO

-- 5

USE master
GO

ALTER DATABASE [c06447]
SET READ_COMMITTED_SNAPSHOT OFF
GO

USE c06447
GO

-- 6.1.1.a
USE [c06447];   --.1
GO

SET implicit_transactions OFF;      --.2
GO

SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;       --.3
GO

BEGIN TRANSACTION t1;       --.4
PRINT @@TRANCOUNT
GO

SELECT sum(PartidosJugados) FROM EstadisticasPorJugador; --.5
GO

-- 6.1.1.b

USE [c06447];                   --.1
GO

SET implicit_transactions OFF;  --.2
GO

BEGIN TRANSACTION t2;           --.3
PRINT @@TRANCOUNT
GO

SELECT * FROM sys.sysprocesses WHERE open_tran = 1;     --.4
GO

UPDATE                                                  --.5
    EstadisticasPorJugador
SET
    PartidosJugados = PartidosJugados + 1
WHERE
    PartidosJugados >=50;
GO

-- 6.1.2.a

SELECT
    sum(PartidosJugados)
FROM
    EstadisticasPorJugador;
GO

-- 6.1.3.b

ROLLBACK TRANSACTION t2;
GO

-- 6.1.4.a

SELECT
    sum(PartidosJugados)
FROM
    EstadisticasPorJugador;
GO

COMMIT TRANSACTION t1;
GO

-- 6.2.1.a
USE [c06447];   --.1
GO

SET implicit_transactions OFF;      --.2
GO

SET TRANSACTION ISOLATION LEVEL READ COMMITTED;       --.3
GO

BEGIN TRANSACTION t1;       --.4
PRINT @@TRANCOUNT
GO

SELECT sum(PartidosJugados) FROM EstadisticasPorJugador; --.5
GO

-- 6.2.1.b

USE [c06447];                   --.1
GO

SET implicit_transactions OFF;  --.2
GO

BEGIN TRANSACTION t2;           --.3
PRINT @@TRANCOUNT
GO

SELECT * FROM sys.sysprocesses WHERE open_tran = 1;     --.4
GO

UPDATE                                                  --.5
    EstadisticasPorJugador
SET
    PartidosJugados = PartidosJugados + 1
WHERE
    PartidosJugados >=50;
GO

-- 6.2.2.a

SELECT
    sum(PartidosJugados)
FROM
    EstadisticasPorJugador;
GO

-- 6.2.3.b

SELECT * FROM sys.sysprocesses WHERE open_tran = 1;
COMMIT TRANSACTION t2;
GO

-- 6.2.4.a
COMMIT TRANSACTION t1;
GO

-- 6.3.1.a
SET implicit_transactions OFF;
GO

SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
GO

BEGIN TRANSACTION t5;
GO

SELECT 
    sum(PartidosJugados)
FROM
    EstadisticasPorJugador;
GO


-- 6.3.2.b
SET implicit_transactions OFF;
GO

BEGIN TRANSACTION t6;
GO

DECLARE @j1 UNIQUEIDENTIFIER;
SELECT
    @j1 = Id
FROM
    Jugador
WHERE
    Nombre = 'Cristiano' 
    AND Apellido = 'Ronaldo';

INSERT INTO EstadisticasPorJugador(
    IdJugador,
    Ano,
    PartidosJugados,
    PartidosGanados,
    TorneosJugados,
    TorneosGanados,
    PuntosAcumulados
)
VALUES (@j1, 2024, 1, 0, 1, 0,0)
GO

-- 6.3.3.b

COMMIT TRANSACTION t6;
GO

-- 6.3.4.a
SELECT
    sum(PartidosJugados)
FROM
    EstadisticasPorJugador;
GO

COMMIT TRANSACTION t5;
GO

-- 6.3.5.a
SET implicit_transactions OFF;
GO

SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
GO

BEGIN TRANSACTION t5;
GO

SELECT 
    sum(PartidosJugados)
FROM
    EstadisticasPorJugador;
GO


-- 6.3.6.b
SET implicit_transactions OFF;
GO

BEGIN TRANSACTION t6;
GO

DECLARE @j1 UNIQUEIDENTIFIER;
SELECT
    @j1 = Id
FROM
    Jugador
WHERE
    Nombre = 'Cristiano' 
    AND Apellido = 'Ronaldo';

UPDATE
    EstadisticasPorJugador
SET
    PartidosJugados = 10
WHERE
    IdJugador = @j1 AND Ano = 2024;
GO

-- 6.3.7.a
SELECT
    sum(PartidosJugados)
FROM
    EstadisticasPorJugador;
GO

COMMIT TRANSACTION t5;
GO

-- 6.3.8.b
COMMIT TRANSACTION t6;
GO

-- 6.3.9.a
SELECT
    sum(PartidosJugados)
FROM
    EstadisticasPorJugador;
GO

-- 6.4.1.a
SET implicit_transactions OFF;
GO

SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
GO

BEGIN TRANSACTION t7;
GO

SELECT
    sum(PartidosJugados)
FROM
    EstadisticasPorJugador;
GO


-- 6.4.2.b
SET implicit_transactions OFF;
GO

BEGIN TRANSACTION t8;
GO

DECLARE @j2 UNIQUEIDENTIFIER;

SELECT
    @j2 = Id
FROM
    Jugador
WHERE
    Nombre = 'Leonel'
    AND Apellido = 'Messi';

INSERT INTO EstadisticasPorJugador(
    IdJugador,
    Ano,PartidosJugados,
    PartidosGanados,
    TorneosJugados,
    TorneosGanados,
    PuntosAcumulados
)
VALUES (@j2, 2024, 1, 0, 1, 0, 0);
GO

-- 6.4.3.a
SELECT
    sum(PartidosJugados)
FROM
    EstadisticasPorJugador;
GO

COMMIT TRANSACTION t7;
GO

-- 6.4.4.b
COMMIT TRANSACTION t8;
GO

SELECT
    sum(PartidosJugados)
FROM
    EstadisticasPorJugador;
GO


-- 7
USE master;
GO

ALTER DATABASE [c06447] SET READ_COMMITTED_SNAPSHOT ON;
GO

USE [c06447];
GO

-- 8.1.a
SELECT
    name,
    CASE is_read_committed_snapshot_on
        WHEN 1 THEN 'YES'
        ELSE 'NO'
    END AS READ_COMMITTED_SNAPSHOT
FROM
    sys.databases
WHERE
    name = 'c06447';
GO

USE [c06447];
GO

SET implicit_transactions OFF;
GO

SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
GO

BEGIN TRANSACTION t9;
GO

SELECT
    e.PartidosJugados
FROM
    EstadisticasPorJugador AS e
    INNER JOIN Jugador AS j ON j.Id = e.IdJugador
WHERE
    j.Nombre = 'Leonel'
    AND j.Apellido = 'Messi'
    AND e.Ano = 2022;
GO

-- 8.2.b
USE [c06447];
GO

SET implicit_transactions OFF;
GO

BEGIN TRANSACTION t10;
GO

UPDATE
    e
SET
    PartidosJugados = PartidosJugados + 10
FROM
    EstadisticasPorJugador AS e
    INNER JOIN Jugador AS j ON j.Id = e.IdJugador
WHERE
    j.Nombre = 'Leonel'
    AND j.Apellido = 'Messi'
    AND e.Ano = 2022;
GO

SELECT
    e.PartidosJugados
FROM
    EstadisticasPorJugador AS e
    INNER JOIN Jugador AS j ON j.Id = e.IdJugador
WHERE
    j.Nombre = 'Leonel'
    AND j.Apellido = 'Messi'
    AND e.Ano = 2022;
GO

-- 8.3.a
SELECT
    e.PartidosJugados
FROM
    EstadisticasPorJugador AS e
    INNER JOIN Jugador AS j ON j.Id = e.IdJugador
WHERE
    j.Nombre = 'Leonel'
    AND j.Apellido = 'Messi'
    AND e.Ano = 2022;
GO

-- 8.4.b
COMMIT TRANSACTION t10;
GO

-- 8.5.a
SELECT
    e.PartidosJugados
FROM
    EstadisticasPorJugador AS e
    INNER JOIN Jugador AS j ON j.Id = e.IdJugador
WHERE
    j.Nombre = 'Leonel'
    AND j.Apellido = 'Messi'
    AND e.Ano = 2022;
GO

COMMIT TRANSACTION t9;
GO

-- 9.1.a
USE master;
GO

ALTER DATABASE [c06447] SET ALLOW_SNAPSHOT_ISOLATION ON;
GO

SELECT
    name,
    snapshot_isolation_state_desc,
    CASE is_read_committed_snapshot_on
        WHEN 1 THEN 'YES'
        ELSE 'NO'
    END AS READ_COMMITTED_SNAPSHOT
FROM
    sys.databases
WHERE
    name = 'c06447';
GO

USE [c06447];
GO

SET implicit_transactions OFF;
GO

SET TRANSACTION ISOLATION LEVEL SNAPSHOT;
GO

BEGIN TRANSACTION t11;
GO

SELECT
    e.PartidosJugados
FROM
    EstadisticasPorJugador AS e
    INNER JOIN Jugador AS j ON j.Id = e.IdJugador
WHERE
    j.Nombre = 'Leonel'
    AND j.Apellido = 'Messi'
    AND e.Ano = 2022;
GO

-- 9.2.b
USE [c06447];
GO

SET implicit_transactions OFF;
GO

BEGIN TRANSACTION t12;
GO

UPDATE
    e
SET
    PartidosJugados = PartidosJugados + 10
FROM
    EstadisticasPorJugador AS e
    INNER JOIN Jugador AS j ON j.Id = e.IdJugador
WHERE
    j.Nombre = 'Leonel'
    AND j.Apellido = 'Messi'
    AND e.Ano = 2022;
GO

SELECT
    e.PartidosJugados
FROM
    EstadisticasPorJugador AS e
    INNER JOIN Jugador AS j ON j.Id = e.IdJugador
WHERE
    j.Nombre = 'Leonel'
    AND j.Apellido = 'Messi'
    AND e.Ano = 2022;
GO

-- 9.3.a
SELECT
    e.PartidosJugados
FROM
    EstadisticasPorJugador AS e
    INNER JOIN Jugador AS j ON j.Id = e.IdJugador
WHERE
    j.Nombre = 'Leonel'
    AND j.Apellido = 'Messi'
    AND e.Ano = 2022;
GO

-- 9.4.b
COMMIT TRANSACTION t12;
GO

-- 9.5.a
SELECT
    e.PartidosJugados
FROM
    EstadisticasPorJugador AS e
    INNER JOIN Jugador AS j ON j.Id = e.IdJugador
WHERE
    j.Nombre = 'Leonel'
    AND j.Apellido = 'Messi'
    AND e.Ano = 2022;
GO

-- 9.6.a
COMMIT TRANSACTION t11;
GO

SELECT
    e.PartidosJugados
FROM
    EstadisticasPorJugador AS e
    INNER JOIN Jugador AS j ON j.Id = e.IdJugador
WHERE
    j.Nombre = 'Leonel'
    AND j.Apellido = 'Messi'
    AND e.Ano = 2022;
GO
