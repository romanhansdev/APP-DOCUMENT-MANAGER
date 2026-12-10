-- Registros operativos de todos los módulos (prevención, calidad, RR.HH., avance).
--
-- Cada registro es una entidad de la app identificada por (módulo, entidad, id).
-- Reglas:
--   * nunca se borra: se anula con motivo y queda visible;
--   * cada cambio sube la versión en 1 (bloqueo optimista) y deja una copia
--     inmutable en registros_historial;
--   * seq crece con cada cambio y sirve de cursor para la sincronización;
--   * RLS aísla por empresa igual que el resto del esquema dm.

-- Roles por módulo -----------------------------------------------------------------
create table dm.usuario_modulos (
  usuario_id uuid not null references dm.usuarios(id),
  empresa_id uuid not null references dm.empresas(id),
  modulo text not null check (modulo in ('prevencion', 'calidad', 'rrhh', 'avance')),
  rol text not null,
  -- Obras o proyectos que puede ver. Vacío = todos los de la empresa.
  alcance text[] not null default '{}',
  asignado_en timestamptz not null default now(),
  asignado_por uuid,
  primary key (usuario_id, modulo),
  constraint rol_valido check (
    (modulo = 'prevencion' and rol in ('jefePrevencion', 'prevencionista', 'supervisor')) or
    (modulo = 'calidad' and rol in ('administrador', 'supervisor')) or
    (modulo = 'rrhh' and rol in ('administrador', 'supervisorObra')) or
    (modulo = 'avance' and rol in ('editor', 'lector'))
  )
);

alter table dm.usuario_modulos enable row level security;
create policy usuario_modulos_leer on dm.usuario_modulos for select to dm_app
  using (empresa_id = dm.ctx_empresa());
create policy usuario_modulos_insertar on dm.usuario_modulos for insert to dm_app
  with check (empresa_id = dm.ctx_empresa() and dm.ctx_actor_tipo() = 'usuario' and dm.ctx_rol() = 'admin');
create policy usuario_modulos_actualizar on dm.usuario_modulos for update to dm_app
  using (empresa_id = dm.ctx_empresa() and dm.ctx_actor_tipo() = 'usuario' and dm.ctx_rol() = 'admin')
  with check (empresa_id = dm.ctx_empresa());
-- Quitar un módulo a un usuario sí se permite (no es un registro firmado); queda auditado desde la API.
create policy usuario_modulos_borrar on dm.usuario_modulos for delete to dm_app
  using (empresa_id = dm.ctx_empresa() and dm.ctx_actor_tipo() = 'usuario' and dm.ctx_rol() = 'admin');
grant select, insert, update, delete on dm.usuario_modulos to dm_app;

-- Registros ----------------------------------------------------------------------------
create sequence dm.registros_seq;

create table dm.registros (
  uid uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references dm.empresas(id),
  modulo text not null,
  entidad text not null,
  id text not null check (length(id) between 1 and 120),
  -- Obra o proyecto al que pertenece, para filtrar por alcance del usuario.
  ambito text,
  version integer not null default 1 check (version >= 1),
  datos jsonb not null check (jsonb_typeof(datos) = 'object' and pg_column_size(datos) <= 262144),
  seq bigint not null default nextval('dm.registros_seq'),
  creado_en timestamptz not null default now(),
  creado_por uuid not null,
  actualizado_en timestamptz not null default now(),
  actualizado_por uuid not null,
  anulado_en timestamptz,
  anulado_por uuid,
  motivo_anulacion text,
  unique (empresa_id, modulo, entidad, id),
  constraint anulacion_completa check (
    (anulado_en is null and anulado_por is null and motivo_anulacion is null) or
    (anulado_en is not null and anulado_por is not null and length(trim(motivo_anulacion)) >= 5)
  )
);
create index on dm.registros (empresa_id, seq);
create index on dm.registros (empresa_id, modulo, entidad);

create table dm.registros_historial (
  id bigserial primary key,
  registro_uid uuid not null references dm.registros(uid),
  empresa_id uuid not null references dm.empresas(id),
  version integer not null,
  datos jsonb not null,
  operacion text not null check (operacion in ('crear', 'actualizar', 'anular')),
  actor_id uuid not null,
  ocurrido_en timestamptz not null default clock_timestamp(),
  unique (registro_uid, version)
);

create or replace function dm.trg_registros_reglas() returns trigger language plpgsql as $$
begin
  if tg_op = 'INSERT' then
    new.version := 1;
    new.seq := nextval('dm.registros_seq');
    new.creado_en := now();
    new.actualizado_en := now();
    new.actualizado_por := new.creado_por;
    if new.anulado_en is not null then
      raise exception 'Un registro no puede nacer anulado' using errcode = 'check_violation';
    end if;
    return new;
  end if;

  if old.anulado_en is not null then
    raise exception 'El registro está anulado y no admite cambios' using errcode = 'check_violation';
  end if;
  if new.empresa_id <> old.empresa_id or new.modulo <> old.modulo or new.entidad <> old.entidad
     or new.id <> old.id or new.uid <> old.uid or new.creado_en <> old.creado_en or new.creado_por <> old.creado_por then
    raise exception 'La identidad de un registro no se puede cambiar' using errcode = 'check_violation';
  end if;
  if new.version <> old.version + 1 then
    raise exception 'Versión fuera de secuencia (esperada %)', old.version + 1 using errcode = 'serialization_failure';
  end if;
  if new.anulado_en is not null and new.datos <> old.datos then
    raise exception 'La anulación no puede modificar el contenido' using errcode = 'check_violation';
  end if;
  new.seq := nextval('dm.registros_seq');
  new.actualizado_en := now();
  return new;
end $$;

create trigger registros_reglas before insert or update on dm.registros
  for each row execute function dm.trg_registros_reglas();

create or replace function dm.trg_registros_historial() returns trigger language plpgsql
security definer set search_path = dm, public as $$
begin
  insert into dm.registros_historial (registro_uid, empresa_id, version, datos, operacion, actor_id)
  values (new.uid, new.empresa_id, new.version, new.datos,
          case when tg_op = 'INSERT' then 'crear' when new.anulado_en is not null then 'anular' else 'actualizar' end,
          case when new.anulado_en is not null then new.anulado_por else new.actualizado_por end);
  return null;
end $$;

create trigger registros_historial after insert or update on dm.registros
  for each row execute function dm.trg_registros_historial();

-- Nada se borra ni se trunca.
create trigger registros_sin_borrado before delete on dm.registros
  for each row execute function dm.trg_inmutable();
create trigger registros_sin_truncate before truncate on dm.registros
  for each statement execute function dm.trg_inmutable();
create trigger historial_sin_cambios before update or delete on dm.registros_historial
  for each row execute function dm.trg_inmutable();
create trigger historial_sin_truncate before truncate on dm.registros_historial
  for each statement execute function dm.trg_inmutable();

alter table dm.registros enable row level security;
create policy registros_leer on dm.registros for select to dm_app
  using (empresa_id = dm.ctx_empresa() and dm.ctx_actor_tipo() in ('usuario', 'fiscalizador'));
create policy registros_insertar on dm.registros for insert to dm_app
  with check (empresa_id = dm.ctx_empresa() and dm.ctx_actor_tipo() = 'usuario' and creado_por = dm.ctx_actor_id());
create policy registros_actualizar on dm.registros for update to dm_app
  using (empresa_id = dm.ctx_empresa() and dm.ctx_actor_tipo() = 'usuario')
  with check (empresa_id = dm.ctx_empresa());
grant select, insert, update on dm.registros to dm_app;
grant usage on sequence dm.registros_seq to dm_app;

alter table dm.registros_historial enable row level security;
create policy historial_leer on dm.registros_historial for select to dm_app
  using (empresa_id = dm.ctx_empresa() and dm.ctx_actor_tipo() in ('usuario', 'fiscalizador'));
grant select on dm.registros_historial to dm_app;

-- Archivos adjuntos de los módulos (fotos, planos, evidencias). Contenido direccionado por hash.
create table dm.archivos (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references dm.empresas(id),
  modulo text not null,
  nombre text not null,
  tipo_mime text not null,
  bytes integer not null check (bytes > 0),
  sha256 text not null check (sha256 ~ '^[0-9a-f]{64}$'),
  storage_key text not null,
  subido_por uuid not null,
  subido_en timestamptz not null default now()
);
create trigger archivos_sin_borrado before delete on dm.archivos
  for each row execute function dm.trg_inmutable();
create trigger archivos_sin_cambios before update on dm.archivos
  for each row execute function dm.trg_inmutable();
alter table dm.archivos enable row level security;
create policy archivos_leer on dm.archivos for select to dm_app
  using (empresa_id = dm.ctx_empresa() and dm.ctx_actor_tipo() in ('usuario', 'fiscalizador'));
create policy archivos_insertar on dm.archivos for insert to dm_app
  with check (empresa_id = dm.ctx_empresa() and dm.ctx_actor_tipo() = 'usuario' and subido_por = dm.ctx_actor_id());
grant select, insert on dm.archivos to dm_app;

-- La asistencia sigue apagada también en la base: aunque la API fallara, no entra un registro.
create or replace function dm.trg_registros_asistencia() returns trigger language plpgsql as $$
begin
  if new.modulo = 'rrhh'
     and new.entidad in ('asistencia_diaria', 'tarjas', 'solicitudes_cambio_asistencia', 'planilla_sueldos', 'tarifas')
     and coalesce(nullif(current_setting('app.asistencia_modo', true), ''), 'apagado') = 'apagado' then
    raise exception 'asistencia_deshabilitada: el registro de asistencia está apagado hasta su certificación'
      using errcode = 'insufficient_privilege';
  end if;
  return new;
end $$;
create trigger registros_asistencia before insert or update on dm.registros
  for each row execute function dm.trg_registros_asistencia();

-- El inicio de sesión devuelve también nombre y correo para mostrarlos en la app.
drop function dm.auth_usuario(text);
create function dm.auth_usuario(p_email text)
returns table (id uuid, empresa_id uuid, rol text, password_hash text, activo boolean, nombre text, email text)
language sql stable security definer set search_path = dm, public as $$
  select u.id, u.empresa_id, u.rol, u.password_hash, u.activo, u.nombre, u.email from dm.usuarios u where lower(u.email) = lower(p_email)
$$;
revoke all on function dm.auth_usuario(text) from public;
