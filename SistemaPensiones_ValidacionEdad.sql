-- ============================================================================
-- CREACIÓN DE LA BASE DE DATOS
-- ============================================================================
DROP DATABASE IF EXISTS SistemaPensiones;
CREATE DATABASE SistemaPensiones;
USE SistemaPensiones;

-- ============================================================================
-- TABLA DE SOLICITANTES
-- ============================================================================
DROP TABLE IF EXISTS Solicitantes;

CREATE TABLE Solicitantes (
    IdSolicitante INT AUTO_INCREMENT PRIMARY KEY,
    NombreCompleto VARCHAR(120) NOT NULL,
    CURP VARCHAR(18) NOT NULL UNIQUE,
    FechaNacimiento DATE NOT NULL,
    EdadCalculada INT NOT NULL,
    DerechoPension VARCHAR(30) NOT NULL,
    FechaRegistro TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================================
-- PROCEDIMIENTO ALMACENADO PARA VALIDAR EDAD Y DERECHO A PENSIÓN
-- ============================================================================
DROP PROCEDURE IF EXISTS ValidarDerechoPension;

DELIMITER //

CREATE PROCEDURE ValidarDerechoPension(
    IN p_nombre VARCHAR(120),
    IN p_curp VARCHAR(18),
    IN p_fecha_nacimiento DATE
)
BEGIN
    DECLARE v_edad INT;
    DECLARE v_estatus_pension VARCHAR(30);

    -- 1. Validar que el nombre no esté vacío
    IF p_nombre IS NULL OR TRIM(p_nombre) = '' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: El nombre del solicitante no puede estar vacío';

    -- 2. Validar longitud básica de la CURP (18 caracteres)
    ELSEIF p_curp IS NULL OR LENGTH(TRIM(p_curp)) <> 18 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: La CURP debe contener exactamente 18 caracteres';

    -- 3. Validar que la fecha de nacimiento sea válida y no sea futura
    ELSEIF p_fecha_nacimiento IS NULL OR p_fecha_nacimiento > CURDATE() THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: La fecha de nacimiento no es válida o es futura';

    ELSE
        -- Calcular la edad exacta al día de hoy
        SET v_edad = TIMESTAMPDIFF(YEAR, p_fecha_nacimiento, CURDATE());

        -- Validar que la edad no sea irreal (ej. mayor a 120 años)
        IF v_edad > 120 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: Edad fuera de rango permitido';
        END IF;

        -- Evaluar criterio de edad para pensión de adulto mayor (>= 65 años)
        IF v_edad >= 65 THEN
            SET v_estatus_pension = 'Aprobado - Con derecho';
        ELSE
            SET v_estatus_pension = 'Rechazado - Edad insuficiente';
        END IF;

        -- Insertar el registro validado en la tabla
        INSERT INTO Solicitantes (
            NombreCompleto,
            CURP,
            FechaNacimiento,
            EdadCalculada,
            DerechoPension
        )
        VALUES (
            TRIM(p_nombre),
            UPPER(TRIM(p_curp)),
            p_fecha_nacimiento,
            v_edad,
            v_estatus_pension
        );
    END IF;
END //

DELIMITER ;

-- ============================================================================
-- PRUEBAS DE EJECUCIÓN
-- ============================================================================

-- Caso 1: Persona con 68 años (Tiene derecho)
CALL ValidarDerechoPension('Roberto Hernández Gómez', 'HEGR580412HTLRB01', '1958-04-12');

-- Caso 2: Persona que acaba de cumplir 65 años (Tiene derecho)
CALL ValidarDerechoPension('María Elena López Ruiz', 'LORM611115MDFPN02', '1961-11-15');

-- Caso 3: Persona de 59 años (Aún no cumple la edad mínima)
CALL ValidarDerechoPension('Carlos Mendoza Pérez', 'MEPC670820HJCZD03', '1967-08-20');

-- Consultar resultados
SELECT * FROM Solicitantes;

-- Prueba de validación de error (Fecha futura - lanza SQLSTATE 45000):
-- CALL ValidarDerechoPension('Usuario Prueba', 'PRUE990101HDFRR04', '2028-01-01');