-- 005: preparación para Supabase y Calidad (hojas de levantamiento y producción).
--
-- Calidad no necesita tablas nuevas: observaciones y producción viajan en dm.registros
-- (modulo = 'calidad'), con RLS por empresa, versiones, anulación y auditoría ya existentes.
-- Esta migración deja la base lista para correr en Supabase.

-- 1) En Supabase el usuario "postgres" no es superusuario. Desde PostgreSQL 16 quien crea
--    un rol no queda como miembro con SET, y la API necesita `set local role dm_app` en
--    cada transacción. Se concede explícitamente al usuario que corre las migraciones.
do $$
begin
  execute format('grant dm_app to %I', current_user);
exception when others then
  raise notice 'grant dm_app to %: %', current_user, sqlerrm;
end $$;

-- 2) Supabase expone por API REST los roles anon y authenticated. El esquema dm es solo
--    para el backend: se les quita todo acceso por si alguien lo agrega a "Exposed schemas".
do $$
declare r text;
begin
  foreach r in array array['anon', 'authenticated'] loop
    if exists (select 1 from pg_roles where rolname = r) then
      execute format('revoke all on schema dm from %I', r);
      execute format('revoke all on all tables in schema dm from %I', r);
      execute format('revoke all on all sequences in schema dm from %I', r);
      execute format('revoke all on all functions in schema dm from %I', r);
      execute format('alter default privileges in schema dm revoke all on tables from %I', r);
      execute format('alter default privileges in schema dm revoke all on functions from %I', r);
    end if;
  end loop;
end $$;

-- 3) Consultas frecuentes de Calidad: registros por proyecto (ámbito) dentro del módulo.
create index if not exists registros_calidad_ambito_idx
  on dm.registros (empresa_id, entidad, ambito)
  where modulo = 'calidad' and anulado_en is null;
