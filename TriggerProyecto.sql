-- =============================================
--  TRIGGERS Y VALIDACIONES ANDREA
-- =============================================

CREATE OR REPLACE FUNCTION verificar_planificador() RETURNS TRIGGER AS $$
DECLARE tipo_detectado CHAR(1);
BEGIN
    SELECT tipo_miembro INTO tipo_detectado FROM Miembro WHERE id_miembro = NEW.id_organizador;
    IF tipo_detectado = 'P' THEN
        RAISE EXCEPTION 'Error de Negocio: Las Personas naturales no tienen permiso para crear Eventos.';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validar_planificador BEFORE INSERT ON Evento
FOR EACH ROW EXECUTE FUNCTION verificar_planificador();


CREATE OR REPLACE FUNCTION disponibilidad_aforo(p_id_evento INT) RETURNS boolean AS $$
DECLARE 
    cantidad_actual INT;
    cantidad_maxima INT; 
BEGIN
    SELECT aforo INTO cantidad_maxima FROM Evento WHERE id_evento = p_id_evento;
    IF cantidad_maxima IS NULL THEN RETURN TRUE; END IF;
    SELECT COUNT(*) INTO cantidad_actual FROM Asiste WHERE id_evento = p_id_evento;
    RETURN cantidad_actual < cantidad_maxima;
END;
$$ LANGUAGE plpgsql;


CREATE OR REPLACE FUNCTION verificar_disponibilidad() RETURNS TRIGGER AS $$
BEGIN
    IF disponibilidad_aforo(NEW.id_evento) = FALSE THEN
        RAISE EXCEPTION 'Error: El evento ha alcanzado su aforo máximo.';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validar_aforo_antes_de_insertar BEFORE INSERT ON Asiste
FOR EACH ROW EXECUTE FUNCTION verificar_disponibilidad();


CREATE OR REPLACE FUNCTION validar_choque_horario() RETURNS TRIGGER AS $$
DECLARE
    v_inicio_nuevo TIMESTAMP;
    v_fin_nuevo TIMESTAMP;
    hay_choque BOOLEAN;
BEGIN
    SELECT (fecha_inicio + hora_inicio), (fecha_fin + hora_fin) INTO v_inicio_nuevo, v_fin_nuevo
    FROM Evento WHERE id_evento = NEW.id_evento;

    SELECT EXISTS (
        SELECT 1 FROM Asiste a JOIN Evento e ON a.id_evento = e.id_evento
        WHERE a.id_persona = NEW.id_persona AND e.id_evento <> NEW.id_evento
          AND ((e.fecha_inicio + e.hora_inicio) < v_fin_nuevo AND (e.fecha_fin + e.hora_fin) > v_inicio_nuevo)
    ) INTO hay_choque;

    IF hay_choque THEN
        RAISE EXCEPTION 'Error: Choque de horario.';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql; 

CREATE TRIGGER trg_validar_choque BEFORE INSERT ON Asiste
FOR EACH ROW EXECUTE FUNCTION validar_choque_horario();

-- =============================================
--  TRIGGERS Y VALIDACIONES MANUEL
-- =============================================

 
  CREATE OR REPLACE FUNCTION CantidadLikesConsecutivos(
         id_miembro_p INT
     )
     RETURNS INT AS $$
     DECLARE
         max_consecutivos INT;
     BEGIN
         -- Esta consulta identifica rachas consecutivas de "me gusta" en publicaciones.
     -- Funciona creando un 'grupo de racha'. Para una serie de "me gusta" en 
        -- publicaciones consecutivas (por ejemplo, id_publicacion 5, 6, 7), la diferencia 
        -- entre el id_publicacion y un número de fila generado (ordenado por fecha_like) 
        -- será constante.
        --
        -- Ejemplo:
        -- id_publicacion | row_num | grupo_racha (id_publicacion - row_num)
        -- ----------------------------------------------------------------
        -- 5              | 1       | 4
        -- 6              | 2       | 4  <-- Mismo grupo
        -- 7              | 3       | 4  <-- Mismo grupo
        -- 10             | 4       | 6
        -- 11             | 5       | 6  <-- Mismo grupo
        --
        -- Luego, contamos los elementos en cada grupo y encontramos el conteo más grande.
    
        WITH LikesConGrupo AS (
            SELECT
                id_publicacion,
                -- La diferencia identifica el grupo de racha.
                (id_publicacion - CAST(ROW_NUMBER() OVER (ORDER BY fecha_like) AS INT)) AS grupo_racha
            FROM
                Gusta_de
            WHERE
                id_miembro = id_miembro_p
        ),
        ConteoPorGrupo AS (
            -- Contar cuántos "me gusta" hay en cada grupo de racha.
            SELECT
                COUNT(*) AS conteo
            FROM
                LikesConGrupo
            GROUP BY
                grupo_racha
        )
        -- Encontrar el conteo máximo de todos los grupos de racha.
        -- Si no hay "me gusta", el resultado será NULL, por lo que COALESCE lo convierte en 0.
        SELECT COALESCE(MAX(conteo), 0)
        INTO max_consecutivos
        FROM ConteoPorGrupo;
   
        RETURN max_consecutivos;
    END;
    $$ LANGUAGE plpgsql;

	 -- Función para el trigger
     CREATE OR REPLACE FUNCTION fn_eliminar_grupo_vacio()
     RETURNS TRIGGER AS $$
     BEGIN
         -- OLD.id_grupo contiene el id del grupo de la fila que fue eliminada en Pertenece
         -- Se verifica si existen otras referencias a ese grupo en la tabla Pertenece
        IF NOT EXISTS (SELECT 1 FROM Pertenece WHERE id_grupo = OLD.id_grupo) THEN
             -- Si no existen más miembros en el grupo, se elimina el grupo de la tabla Grupo
             DELETE FROM Grupo WHERE id_grupo = OLD.id_grupo;
        END IF;
        RETURN OLD;
    END;
    $$ LANGUAGE plpgsql;
    
    -- Creación del trigger
    CREATE TRIGGER trg_eliminar_grupo_despues_de_borrado_en_pertenece
    AFTER DELETE ON Pertenece
    FOR EACH ROW
    EXECUTE FUNCTION fn_eliminar_grupo_vacio();


-- =============================================
--  TRIGGERS Y VALIDACIONES MIGUEL
-- =============================================

CREATE OR REPLACE FUNCTION chk_recurso_duplicado()
RETURNS TRIGGER 
LANGUAGE plpgsql
AS $$
DECLARE
    existe_duplicado BOOLEAN; 
BEGIN
    SELECT EXISTS (
        SELECT 1
        FROM Recurso R
        WHERE R.nombre_recurso = NEW.nombre_recurso
          AND R.id_usuario_comparte = NEW.id_usuario_comparte
    ) INTO existe_duplicado;

    IF existe_duplicado THEN
        RAISE EXCEPTION 'ERROR: El usuario ID %s ya subió el recurso "%s".',
            NEW.id_usuario_comparte, NEW.nombre_recurso; -- <-- PUNTO Y COMA FALTANTE AGREGADO
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER evitar_recurso_duplicado
BEFORE INSERT ON Recurso
FOR EACH ROW
EXECUTE FUNCTION chk_recurso_duplicado();



