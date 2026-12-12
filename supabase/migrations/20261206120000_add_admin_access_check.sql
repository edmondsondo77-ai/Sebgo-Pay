BEGIN;

-- Contrôle centralisé de l'accès administrateur.
-- Aucun accès direct à admin_users depuis le client.
-- Les deux conditions doivent être satisfaites :
-- administrateur actif ET profil actif.

CREATE OR REPLACE FUNCTION public.is_current_user_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
    SELECT
        auth.uid() IS NOT NULL
        AND EXISTS (
            SELECT 1
            FROM public.admin_users AS a
            INNER JOIN public.profiles AS p
                ON p.id = a.user_id
            WHERE a.user_id = auth.uid()
              AND a.is_active IS TRUE
              AND p.is_active IS TRUE
        );
$function$;

REVOKE ALL ON FUNCTION public.is_current_user_admin()
    FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.is_current_user_admin()
    TO authenticated;

COMMIT;
