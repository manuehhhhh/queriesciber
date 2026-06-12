-- =============================================
--  FUNCION DE ANDREA
-- =============================================

CREATE OR REPLACE FUNCTION disponibilidad_aforo(
    p_id_evento INT 
) 
RETURNS boolean
AS $$
DECLARE 
    cantidad_actual INT;
    cantidad_maxima INT; 
BEGIN
    SELECT aforo INTO cantidad_maxima
    FROM Evento
    WHERE id_evento = p_id_evento;

    IF cantidad_maxima IS NULL THEN
        RETURN TRUE;
    END IF;

    SELECT COUNT(*) INTO cantidad_actual
    FROM Asiste
    WHERE id_evento = p_id_evento;
    
    IF cantidad_actual >= cantidad_maxima THEN
        RETURN FALSE; 
    ELSE 
        RETURN TRUE;  
    END IF; 
END;
$$ LANGUAGE plpgsql;



CREATE OR REPLACE FUNCTION lista_detallada_asistentes(p_id_evento INT)
RETURNS TABLE (
    nombre_asistente TEXT,
    correo_contacto TEXT,
    rol_universitario TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        (Per.nombres || ' ' || Per.apellidos)::TEXT AS nombre_asistente,
        Per.correo_universitario::TEXT,
        
        -- LÓGICA DE IDENTIDAD (El corazón de la función)
        CASE 
            -- 1. ¿Es Profesor? -> Mostramos su Escuela
            WHEN Prof.id_miembro IS NOT NULL THEN 
                ('Profesor (' || COALESCE(Esc.nombre_escuela, 'Sin escuela asignada') || ')')::TEXT
            
            -- 2. ¿Es Personal Administrativo? -> Mostramos su Dependencia
            WHEN Pers.id_miembro IS NOT NULL THEN 
                ('Personal (' || COALESCE(Dep.nombre_dependencia, 'Sin dependencia') || ')')::TEXT
            
            -- 3. ¿Es Estudiante? -> Mostramos su Carrera
            WHEN Est.id_miembro IS NOT NULL THEN 
                ('Estudiante de ' || COALESCE(Car.nombre_carrera, 'Carrera no registrada'))::TEXT
            
            -- 4. ¿Es Egresado? -> Mostramos su Profesión
            WHEN Egre.id_miembro IS NOT NULL THEN 
                ('Egresado de ' || COALESCE(CarEgre.nombre_carrera, 'Carrera no registrada'))::TEXT
            
        END AS rol_universitario

    FROM Asiste A
    -- Unimos con Persona (Base)
    JOIN Persona Per ON A.id_persona = Per.id_miembro
    
    -- LEFT JOINS para verificar cada rol (Usamos LEFT porque puede NO ser ese rol)
    
    -- A. Verificar si es Profesor
    LEFT JOIN Profesor Prof ON Per.id_miembro = Prof.id_miembro
    LEFT JOIN Trabaja_con TC ON Prof.id_miembro = TC.id_profesor
    LEFT JOIN Escuela Esc ON TC.id_escuela = Esc.id_escuela
    
    -- B. Verificar si es Personal
    LEFT JOIN Personal Pers ON Per.id_miembro = Pers.id_miembro
    LEFT JOIN Trabaja_para TP ON Pers.id_miembro = TP.id_personal
    LEFT JOIN Dependencia_universitaria Dep ON TP.id_dependencia = Dep.id_miembro
    
    -- C. Verificar si es Estudiante
    LEFT JOIN Estudiante Est ON Per.id_miembro = Est.id_miembro
    LEFT JOIN Estudia E ON Est.id_miembro = E.id_estudiante
    LEFT JOIN Carrera Car ON E.id_carrera = Car.id_carrera
    
    -- D. Verificar si es Egresado
    LEFT JOIN Egresado Egre ON Per.id_miembro = Egre.id_miembro
    LEFT JOIN Se_graduo_de Grad ON Egre.id_miembro = Grad.id_egresado
    LEFT JOIN Carrera CarEgre ON Grad.id_carrera = CarEgre.id_carrera

    WHERE A.id_evento = p_id_evento;
END;
$$ LANGUAGE plpgsql;

-- =============================================
--  FUNCION DE MANUEL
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

-- =============================================
--  FUNCION DE MIGUEL
-- =============================================

CREATE OR REPLACE FUNCTION obtener_nombre_facultad_por_dependencia(p_id_dependencia INT)
RETURNS VARCHAR AS $$
DECLARE
    nombre_facultad VARCHAR;
BEGIN
    SELECT f.id_facultad::VARCHAR
    INTO nombre_facultad
    FROM Facultad f
    WHERE f.id_dependencia = p_id_dependencia;
    IF nombre_facultad IS NULL THEN
        RETURN 'No existe facultad asociada a esta dependencia';
    END IF;

    RETURN nombre_facultad;
END;
$$ LANGUAGE plpgsql;
