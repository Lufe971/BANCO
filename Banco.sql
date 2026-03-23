USE master;
GO
IF EXISTS (SELECT * FROM sys.databases WHERE name = 'Banco')
    DROP DATABASE Banco;
GO
CREATE DATABASE Banco;
GO
USE Banco;
GO

-- =============================================
-- 1. CREACIÓN DE TABLAS (DDL)
-- =============================================

-- Tabla Sucursal
CREATE TABLE Sucursal (
    idSucursal INT PRIMARY KEY IDENTITY(1,1),
    numeroSucursal VARCHAR(10) NOT NULL,
    direccion VARCHAR(100) NOT NULL,
    telefono VARCHAR(20),
    ciudad VARCHAR(50) NOT NULL
);

-- Tabla Cliente (Entidad General)
CREATE TABLE Cliente (
    idCliente INT PRIMARY KEY IDENTITY(1,1),
    codigoCliente VARCHAR(20) UNIQUE NOT NULL,
    nombre VARCHAR(100) NOT NULL,
    direccion VARCHAR(100),
    tipoCliente VARCHAR(20) -- 'Persona' o 'Organizacion'
);

-- Tabla Persona (Especialización de Cliente)
CREATE TABLE Persona (
    idCliente INT PRIMARY KEY,
    fechaNacimiento DATE NOT NULL,
    genero VARCHAR(10),
    FOREIGN KEY (idCliente) REFERENCES Cliente(idCliente)
);

-- Tabla Organizacion (Especialización de Cliente)
CREATE TABLE Organizacion (
    idCliente INT PRIMARY KEY,
    tipoOrg VARCHAR(50) NOT NULL, -- Empresa, Institución Pública, etc.
    representante VARCHAR(100),
    numEmpleados INT,
    FOREIGN KEY (idCliente) REFERENCES Cliente(idCliente)
);

-- Tabla Cuenta
CREATE TABLE Cuenta (
    idCuenta INT PRIMARY KEY IDENTITY(1,1),
    numeroCuenta VARCHAR(20) UNIQUE NOT NULL,
    saldoActual DECIMAL(18,2) DEFAULT 0,
    saldoPromedio DECIMAL(18,2) DEFAULT 0,
    tipoCuenta VARCHAR(15), -- 'Ahorro' o 'Corriente'
    idCliente INT NOT NULL,
    idSucursal INT NOT NULL,
    FOREIGN KEY (idCliente) REFERENCES Cliente(idCliente),
    FOREIGN KEY (idSucursal) REFERENCES Sucursal(idSucursal)
);
GO

-- =============================================
-- 2. MODIFICACIÓN DE TABLAS (ALTER TABLE)
-- =============================================

-- a. Adicionar campo y eliminarlo
ALTER TABLE Cliente ADD telefono_contacto VARCHAR(20);
GO
ALTER TABLE Cliente DROP COLUMN telefono_contacto;
GO

-- b. Modificar un campo (Longitud de dirección)
ALTER TABLE Sucursal ALTER COLUMN direccion VARCHAR(150);
GO

-- d. Adicionar un CONSTRAINT CHECK para el tipo de cuenta
ALTER TABLE Cuenta ADD CONSTRAINT CK_tipo_cuenta 
CHECK (tipoCuenta IN ('Ahorro', 'Corriente'));
GO

-- e. Cambiar nombre de tabla (Organizacion -> Empresa)
EXEC sp_rename 'Organizacion', 'Empresa';
GO

-- f. Crear índice no agrupado por código de cliente
CREATE NONCLUSTERED INDEX IX_CodigoCliente ON Cliente(codigoCliente);
GO

-- =============================================
-- 3. INSERCIÓN DE DATOS (DML)
-- =============================================

INSERT INTO Sucursal (numeroSucursal, direccion, telefono, ciudad) VALUES 
('S001', 'Calle 10 #45-20', '6012345', 'Bogotá'),
('S002', 'Av El Poblado 12', '6045678', 'Medellín');

INSERT INTO Cliente (codigoCliente, nombre, direccion, tipoCliente) VALUES 
('C001', 'Juan Perez', 'Calle 1', 'Persona'),
('C002', 'Tech Corp', 'Av 50', 'Organizacion'),
('C003', 'Maria Lopez', 'Calle 80', 'Persona');

INSERT INTO Persona (idCliente, fechaNacimiento, genero) VALUES 
(1, '1990-05-15', 'Masculino'),
(3, '1985-11-20', 'Femenino');

INSERT INTO Empresa (idCliente, tipoOrg, representante, numEmpleados) VALUES 
(2, 'Privada', 'Carlos Slim', 500);

INSERT INTO Cuenta (numeroCuenta, saldoActual, saldoPromedio, tipoCuenta, idCliente, idSucursal) VALUES 
('1010-1', 5000000, 4500000, 'Ahorro', 1, 1),
('2020-2', 12000000, 11000000, 'Corriente', 2, 1),
('3030-3', 150000, 200000, 'Ahorro', 3, 2);
GO

-- =============================================
-- 4. OPERACIONES Y CONSULTAS
-- =============================================

-- 2 Operadores relacionales y lógicos
SELECT * FROM Cuenta WHERE saldoActual > 1000000 AND tipoCuenta = 'Ahorro';
SELECT * FROM Cliente WHERE tipoCliente = 'Persona' OR nombre LIKE 'T%';

-- 2 con IS NULL
SELECT * FROM Cliente WHERE direccion IS NULL;
SELECT * FROM Empresa WHERE representante IS NULL;

-- 2 LEFT JOIN (Clientes sin cuenta)
SELECT c.nombre, q.numeroCuenta 
FROM Cliente c 
LEFT JOIN Cuenta q ON c.idCliente = q.idCliente;

-- 2 Agrupamiento con HAVING (Sucursales con saldo total alto)
SELECT idSucursal, SUM(saldoActual) as TotalSaldos 
FROM Cuenta 
GROUP BY idSucursal 
HAVING SUM(saldoActual) > 5000000;

-- 4 Subconsultas (IN, NOT IN, EXISTS, NOT EXISTS)
SELECT nombre FROM Cliente WHERE idCliente IN (SELECT idCliente FROM Cuenta);
SELECT nombre FROM Cliente WHERE idCliente NOT IN (SELECT idCliente FROM Cuenta WHERE tipoCuenta = 'Corriente');
SELECT nombre FROM Cliente c WHERE EXISTS (SELECT 1 FROM Persona p WHERE p.idCliente = c.idCliente);
SELECT numeroSucursal FROM Sucursal s WHERE NOT EXISTS (SELECT 1 FROM Cuenta q WHERE q.idSucursal = s.idSucursal);

-- =============================================
-- 5. VISTAS
-- =============================================

-- Vista 1: 3 Inner Joins + WHERE
CREATE VIEW vw_DetalleCuentasBogota AS
SELECT c.nombre, q.numeroCuenta, s.ciudad
FROM Cliente c
INNER JOIN Cuenta q ON c.idCliente = q.idCliente
INNER JOIN Sucursal s ON q.idSucursal = s.idSucursal
WHERE s.ciudad = 'Bogotá';
GO

-- Vista 2: 3 Inner Joins + HAVING
CREATE VIEW vw_SaldosPorSucursal AS
SELECT s.numeroSucursal, COUNT(q.idCuenta) as CantidadCuentas
FROM Sucursal s
INNER JOIN Cuenta q ON s.idSucursal = q.idSucursal
INNER JOIN Cliente c ON q.idCliente = c.idCliente
GROUP BY s.numeroSucursal
HAVING COUNT(q.idCuenta) >= 1;
GO

-- =============================================
-- 6. TABLA TEMPORAL
-- =============================================
SELECT c.nombre, q.numeroCuenta, q.saldoActual
INTO #CuentasVip
FROM Cliente c
INNER JOIN Cuenta q ON c.idCliente = q.idCliente
WHERE q.saldoActual > 10000000;

SELECT * FROM #CuentasVip;
