-- =============================================
--  PROCEDIMIENTOS DE ANDREA
-- =============================================

CREATE OR REPLACE PROCEDURE registrar_estudiante(p_id_miembro INT, p_id_carrera INT)
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO Estudiante (id_miembro) VALUES (p_id_miembro);
    IF p_id_carrera IS NOT NULL THEN
        INSERT INTO Estudia(id_estudiante, id_carrera, fecha_inicio)
        VALUES (p_id_miembro, p_id_carrera, CURRENT_DATE);
    END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE registrar_profesor(
    p_id_miembro INT, p_ensena_desde DATE, p_categoria VARCHAR, p_dedicacion VARCHAR,
    p_id_escuela INT, p_id_carrera INT   
)
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO Profesor (id_miembro, ensena_desde, categoria, dedicacion)
    VALUES (p_id_miembro, p_ensena_desde, p_categoria, p_dedicacion);
    IF p_id_escuela IS NOT NULL THEN
        INSERT INTO Trabaja_con (id_profesor, id_escuela, fecha_ingreso)
        VALUES (p_id_miembro, p_id_escuela, CURRENT_DATE);
    END IF;
    IF p_id_carrera IS NOT NULL THEN
        INSERT INTO Ensena_en(id_profesor, id_carrera) VALUES (p_id_miembro, p_id_carrera);
    END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE registrar_egresado(
    p_id_miembro INT,
    p_fecha_graduacion DATE,
    p_id_carrera INT 
)
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO Egresado (id_miembro) VALUES (p_id_miembro);

    IF p_id_carrera IS NOT NULL THEN
        INSERT INTO Se_graduo_de(id_egresado, id_carrera, fecha_graduacion)
        VALUES (p_id_miembro, p_id_carrera, p_fecha_graduacion);
    END IF;
END;
$$; 

CREATE OR REPLACE PROCEDURE registrar_personal(
    p_id_miembro INT, p_cargo VARCHAR, p_id_dependencia INT, p_fecha_ingreso DATE
)
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO Personal (id_miembro, cargo) VALUES (p_id_miembro, p_cargo);
    IF p_id_dependencia IS NOT NULL THEN
        INSERT INTO Trabaja_para(id_personal, id_dependencia, fecha_ingreso)
        VALUES (p_id_miembro, p_id_dependencia, COALESCE(p_fecha_ingreso, CURRENT_DATE));
    END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE registrar_persona_miembro(
    p_tipo_doc CHAR, p_num_doc INT, p_nombres VARCHAR, p_apellidos VARCHAR,
    p_fecha_nac DATE, p_sexo CHAR, p_correo_uni VARCHAR, 
    p_es_estudiante BOOLEAN DEFAULT FALSE, p_es_profesor BOOLEAN DEFAULT FALSE,
    p_es_egresado BOOLEAN DEFAULT FALSE, p_es_personal BOOLEAN DEFAULT FALSE,
    p_prof_inicio DATE DEFAULT NULL, p_prof_cat VARCHAR DEFAULT NULL, p_prof_dedic VARCHAR DEFAULT NULL, 
    p_egre_fecha DATE DEFAULT NULL, p_pers_cargo VARCHAR DEFAULT NULL, p_pers_inicio DATE DEFAULT NULL, 
    p_id_carrera INT DEFAULT NULL, p_id_carrera_egreso INT DEFAULT NULL,
    p_id_escuela INT DEFAULT NULL, p_id_dependencia INT DEFAULT NULL  
)
LANGUAGE plpgsql AS $$
DECLARE v_new_id INT; v_usuario_generado VARCHAR(50); 
BEGIN
    v_usuario_generado := SPLIT_PART(p_correo_uni, '@', 1);
    INSERT INTO Miembro (nombre_usuario, tipo_miembro, foto_perfil, fecha_registro)
    VALUES (v_usuario_generado, 'P', NULL, CURRENT_DATE) RETURNING id_miembro INTO v_new_id;
    
    INSERT INTO Persona (id_miembro, tipo_documento, numero_documento, nombres, apellidos, fecha_nacimiento, sexo, correo_universitario) 
    VALUES (v_new_id, p_tipo_doc, p_num_doc, p_nombres, p_apellidos, p_fecha_nac, p_sexo, p_correo_uni);

    IF p_es_estudiante THEN CALL registrar_estudiante(v_new_id, p_id_carrera); END IF;
    IF p_es_profesor THEN CALL registrar_profesor(v_new_id, p_prof_inicio, p_prof_cat, p_prof_dedic, p_id_escuela, p_id_carrera); END IF;
    IF p_es_egresado THEN CALL registrar_egresado(v_new_id, p_egre_fecha, p_id_carrera_egreso); END IF;
    IF p_es_personal THEN CALL registrar_personal(v_new_id, p_pers_cargo, p_id_dependencia, p_pers_inicio); END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE registrar_dependencia(
    p_nombre_dep VARCHAR, p_telefono VARCHAR, p_correo VARCHAR, p_descripcion TEXT
)
LANGUAGE plpgsql AS $$
DECLARE v_new_id INT; v_usuario_generado VARCHAR(50); 
BEGIN
    v_usuario_generado := SPLIT_PART(p_correo, '@', 1);
    INSERT INTO Miembro (nombre_usuario, tipo_miembro, foto_perfil, fecha_registro)
    VALUES (v_usuario_generado, 'D', NULL, CURRENT_DATE) RETURNING id_miembro INTO v_new_id;
    
    INSERT INTO Dependencia_universitaria (id_miembro, nombre_dependencia, telefono, correo_contacto, descripcion) 
    VALUES (v_new_id, p_nombre_dep, p_telefono, p_correo, p_descripcion);
END;
$$;

CREATE OR REPLACE PROCEDURE registrar_organizacion(
    p_nombre_org VARCHAR, p_tipo_doc CHAR, p_num_doc INT, p_correo VARCHAR, p_descripcion TEXT
)
LANGUAGE plpgsql AS $$
DECLARE v_new_id INT; v_usuario_generado VARCHAR(50); 
BEGIN
    v_usuario_generado := SPLIT_PART(p_correo, '@', 1);
    INSERT INTO Miembro (nombre_usuario, tipo_miembro, foto_perfil, fecha_registro)
    VALUES (v_usuario_generado, 'O', NULL, CURRENT_DATE) RETURNING id_miembro INTO v_new_id;
    
    INSERT INTO Organizacion_asociada (id_miembro, nombre_organizacion, tipo_documento, numero_documento, correo_contacto, descripcion) 
    VALUES (v_new_id, p_nombre_org, p_tipo_doc, p_num_doc, p_correo, p_descripcion);
END;
$$;

-- =============================================
--  PROCEDIMIENTOS DE  MANUEL
-- =============================================

CREATE OR REPLACE PROCEDURE trasladar_estudiante_a_graduado(
        p_id_estudiante INT,
        p_id_carrera INT,
        p_fecha_graduacion DATE
    )
    LANGUAGE plpgsql
    AS $$
    DECLARE
        v_remaining_studies INT;
    BEGIN
        -- 1. Validar que el ID corresponde a un estudiante existente.
        IF NOT EXISTS (SELECT 1 FROM Estudiante WHERE id_miembro = p_id_estudiante) THEN
            RAISE EXCEPTION 'El ID % no corresponde a un estudiante registrado.', p_id_estudiante;
        END IF;
   
        -- 2. Validar que el estudiante está inscrito en la carrera indicada.
        IF NOT EXISTS (SELECT 1 FROM Estudia WHERE id_estudiante = p_id_estudiante AND id_carrera =
      p_id_carrera) THEN
            RAISE EXCEPTION 'El estudiante con ID % no está inscrito en la carrera con ID %.',
      p_id_estudiante, p_id_carrera;
        END IF;
   
        -- 3. Insertar al estudiante en la tabla de Egresados.
        --    Si ya existe (porque se graduó de otra carrera), no se produce error.
        INSERT INTO Egresado (id_miembro)
        VALUES (p_id_estudiante)
        ON CONFLICT (id_miembro) DO NOTHING;
   
        -- 4. Registrar la graduación en la tabla de relación 'Se_graduo_de'.
        INSERT INTO Se_graduo_de (id_egresado, id_carrera, fecha_graduacion)
        VALUES (p_id_estudiante, p_id_carrera, p_fecha_graduacion);
   
        -- 5. Eliminar la relación de estudio para la carrera de la que se gradúa.
        DELETE FROM Estudia
        WHERE id_estudiante = p_id_estudiante AND id_carrera = p_id_carrera;
   
   -- 6. Verificar si el estudiante sigue cursando otras carreras.
        SELECT COUNT(*)
        INTO v_remaining_studies
        FROM Estudia
        WHERE id_estudiante = p_id_estudiante;
   
        -- 7. Si no le quedan carreras por cursar, se elimina de la tabla Estudiante.
        --    Esto completa la transición de "estudiante" a "egresado".
        IF v_remaining_studies = 0 THEN
            DELETE FROM Estudiante
            WHERE id_miembro = p_id_estudiante;
        END IF;
   
        -- La transacción se confirma automáticamente al finalizar el procedure sin errores.
        -- Si se lanza una excepción, todos los cambios se revierten.
   END;
 $$;


-- =============================================
--  PROCEDIMIENTOS DE  MIGUEL
-- =============================================

CREATE OR REPLACE PROCEDURE ActualizarContactoDependencia (
    p_id_miembro INT,
    p_nuevo_telefono VARCHAR(20),
    p_nuevo_correo VARCHAR(50)
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Dependencia_universitaria WHERE id_miembro = p_id_miembro) THEN
        RAISE EXCEPTION 'ERROR: No se encontró la Dependencia Universitaria con ID %.', p_id_miembro;
    END IF;
    UPDATE Dependencia_universitaria
    SET 
        telefono = COALESCE(NULLIF(p_nuevo_telefono, ''), telefono),
        correo_contacto = COALESCE(NULLIF(p_nuevo_correo, ''), correo_contacto)
    WHERE 
        id_miembro = p_id_miembro;
    RAISE NOTICE 'INFO: Contacto de la Dependencia % actualizado exitosamente.', p_id_miembro;

END;
$$;