-- =====================================================================================
-- SCRIPT DE SEGURIDAD: RLS (ROW LEVEL SECURITY)
-- =====================================================================================

-- 1. LIMPIEZA DE SEGURIDAD PREVIA (Para evitar errores de "ya existe")
-- =====================================================================================
DROP POLICY IF EXISTS politica_ver_posts ON Post;
ALTER TABLE Post DISABLE ROW LEVEL SECURITY;

-- Borramos usuarios de prueba si existen para recrearlos limpios
DROP USER IF EXISTS "avmendoza.23";
DROP USER IF EXISTS "carodriguez.23";
DROP USER IF EXISTS "admin_social";
DROP ROLE IF EXISTS rol_miembro_social;


-- 2. CREACIÓN DE ROLES Y USUARIOS
-- =====================================================================================
-- A. Rol Genérico (Grupo)
CREATE ROLE rol_miembro_social;

-- B. Superusuario Admin (Ve todo)
CREATE USER "admin_social" WITH PASSWORD 'admin123';
ALTER USER "admin_social" WITH SUPERUSER; 

-- C. Usuarios Normales (Coinciden con tu data de la Tabla Miembro)
-- Usuario ID 1: Andrea
CREATE USER "avmendoza.23" WITH PASSWORD '1234';
GRANT rol_miembro_social TO "avmendoza.23";

-- Usuario ID 2: Carlos
CREATE USER "carodriguez.23" WITH PASSWORD '1234';
GRANT rol_miembro_social TO "carodriguez.23";


-- 3. PERMISOS DE ACCESO (La "Puerta")
-- =====================================================================================
-- Revocar acceso público (Nadie entra sin permiso)
REVOKE ALL ON Post FROM PUBLIC;
REVOKE ALL ON Miembro FROM PUBLIC;
REVOKE ALL ON Se_relaciona FROM PUBLIC;

-- Dar permiso de lectura al rol de grupo
GRANT SELECT ON Post TO rol_miembro_social;
GRANT SELECT ON Miembro TO rol_miembro_social;       -- Necesario para buscar su propio ID
GRANT SELECT ON Se_relaciona TO rol_miembro_social;  -- Necesario para ver si son amigos


-- 4. POLÍTICA DE SEGURIDAD (El "Filtro")
-- =====================================================================================
-- Activar el candado en la tabla Post
ALTER TABLE Post ENABLE ROW LEVEL SECURITY;

-- Crear la Regla: "Solo veo mis posts y los de mis amigos confirmados"
CREATE POLICY politica_ver_posts ON Post
FOR SELECT
TO rol_miembro_social, public
USING (
    -- CASO 1: Soy Admin
    current_user = 'admin_social'
    
    OR
    
    -- CASO 2: El post es mío
    id_usuario = (SELECT id_miembro FROM Miembro WHERE nombre_usuario = current_user)
    
    OR
    
    -- CASO 3: El post es de un AMIGO (Relación 'AMIGO' y 'ACEPTADA')
    EXISTS (
        SELECT 1 
        FROM Se_relaciona 
        WHERE naturaleza_del_vinculo = 'AMIGO'
          AND estado_vinculo = 'ACEPTADA'
          AND (
              -- Chequeo bidireccional (porque son amigos simétricos)
              (id_solicitador = (SELECT id_miembro FROM Miembro WHERE nombre_usuario = current_user) 
               AND id_receptor = Post.id_usuario)
              OR
              (id_receptor = (SELECT id_miembro FROM Miembro WHERE nombre_usuario = current_user) 
               AND id_solicitador = Post.id_usuario)
          )
    )
);

SET ROLE "avmendoza.23";

SELECT id_post, contenido_textual_post, id_usuario 
FROM Post;

RESET ROLE;
SELECT count(*) FROM Post; 

