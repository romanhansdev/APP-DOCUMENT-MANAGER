-- Document Manager: esquema inicial
-- Requisitos: DOC-01..10, EPP-01..02, CHA-01..03, ASI-01..06 (apagado), SEG-01..07
-- Contexto por transacción (lo fija el servidor con set_config(..., true)):
--   app.empresa_id   uuid de la empresa del actor
--   app.actor_tipo   'usuario' | 'trabajador' | 'fiscalizador' | 'sistema'
--   app.actor_id     uuid del actor
--   app.rol          rol del usuario de empresa (admin, rrhh, prevencionista, supervisor)
--   app.asistencia_modo  'apagado' | 'demo' | 'autorizado' (variable de entorno del servidor)

create extension if not exists pgcrypto;

-- Rol con el que se conecta la aplicación: sin BYPASSRLS, sin ser dueño de las tablas.
do $$ begin
  if not exists (select 1 from pg_roles where rolname = 'dm_app') then
    create role dm_app nologin;
  end if;
end $$;

create schema if not exists dm;
grant usage on schema dm to dm_app;

-- Helpers de contexto ---------------------------------------------------------
create or replace function dm.ctx_empresa() returns uuid language sql stable as $$
  select nullif(current_setting('app.empresa_id', true), '')::uuid
$$;
create or replace function dm.ctx_actor_tipo() returns text language sql stable as $$
  select coalesce(nullif(current_setting('app.actor_tipo', true), ''), 'anonimo')
$$;
create or replace function dm.ctx_actor_id() returns uuid language sql stable as $$
  select nullif(current_setting('app.actor_id', true), '')::uuid
$$;
create or replace function dm.ctx_rol() returns text language sql stable as $$
  select nullif(current_setting('app.rol', true), '')
$$;
-- Escritura permitida: actor de la empresa que no sea fiscalizador (el portal es solo lectura).
create or replace function dm.ctx_puede_escribir() returns boolean language sql stable as $$
  select dm.ctx_actor_tipo() in ('usuario', 'trabajador', 'sistema')
$$;

-- Empresas ---------------------------------------------------------------------
create table dm.empresas (
  id uuid primary key default gen_random_uuid(),
  rut text not null unique,
  razon_social text not null,
  dominios_corporativos text[] not null default '{}',
  es_demo boolean not null default false,
  -- Asistencia: solo se habilita con certificación externa + autorización DT (Res. Exenta 38)
  asistencia_autorizacion_dt text,
  asistencia_certificadora text,
  creada_en timestamptz not null default now()
);

create table dm.usuarios (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references dm.empresas(id),
  email text not null,
  nombre text not null,
  rol text not null check (rol in ('admin', 'rrhh', 'prevencionista', 'supervisor')),
  password_hash text not null,
  activo boolean not null default true,
  creado_en timestamptz not null default now(),
  unique (email)
);

create table dm.trabajadores (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references dm.empresas(id),
  rut text not null,
  nombre text not null,
  cargo text,
  correo_personal text not null,
  -- Credencial propia del trabajador. La empresa nunca la conoce: la define el trabajador
  -- con un enlace enviado a su correo personal (DOC-10).
  clave_hash text,
  enrolamiento_token_hash text,
  enrolamiento_expira timestamptz,
  activo boolean not null default true,
  creado_en timestamptz not null default now(),
  unique (empresa_id, rut)
);

-- DOC-07: la casilla debe ser personal, no un dominio de la empresa.
create or replace function dm.trg_correo_personal() returns trigger language plpgsql as $$
declare
  dominios text[];
  dominio text := lower(split_part(new.correo_personal, '@', 2));
begin
  if new.correo_personal !~* '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    raise exception 'correo_personal invalido' using errcode = 'check_violation';
  end if;
  select dominios_corporativos into dominios from dm.empresas where id = new.empresa_id;
  if dominio = any (select lower(unnest(dominios))) then
    raise exception 'correo_personal no puede ser del dominio de la empresa' using errcode = 'check_violation';
  end if;
  return new;
end $$;
create trigger correo_personal before insert or update of correo_personal on dm.trabajadores
  for each row execute function dm.trg_correo_personal();

-- Sesiones -----------------------------------------------------------------------
create table dm.sesiones (
  id uuid primary key default gen_random_uuid(),
  token_hash text not null unique,
  actor_tipo text not null check (actor_tipo in ('usuario', 'trabajador', 'fiscalizador')),
  actor_id uuid not null,
  empresa_id uuid not null references dm.empresas(id),
  rol text,
  ip text,
  creada_en timestamptz not null default now(),
  expira_en timestamptz not null,
  revocada_en timestamptz
);

-- Auditoría (SEG-05): solo inserción, hash encadenado -----------------------------
create table dm.audit_log (
  id bigserial primary key,
  empresa_id uuid references dm.empresas(id),
  ocurrido_en timestamptz not null default clock_timestamp(),
  actor_tipo text not null,
  actor_id uuid,
  accion text not null,
  objeto_tipo text,
  objeto_id uuid,
  detalle jsonb not null default '{}',
  ip text,
  prev_hash text not null,
  hash text not null
);
create index on dm.audit_log (empresa_id, ocurrido_en);

create or replace function dm.audit_canonico(r dm.audit_log) returns text language sql immutable as $$
  select concat_ws('|', r.id::text, coalesce(r.empresa_id::text, ''), to_char(r.ocurrido_en at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
    r.actor_tipo, coalesce(r.actor_id::text, ''), r.accion, coalesce(r.objeto_tipo, ''), coalesce(r.objeto_id::text, ''),
    r.detalle::text, coalesce(r.ip, ''), r.prev_hash)
$$;

create or replace function dm.trg_audit_encadenar() returns trigger language plpgsql as $$
declare ultimo text;
begin
  -- Serializa inserciones para que la cadena sea lineal.
  perform pg_advisory_xact_lock(hashtext('dm.audit_log'));
  select hash into ultimo from dm.audit_log order by id desc limit 1;
  new.ocurrido_en := clock_timestamp();
  new.prev_hash := coalesce(ultimo, repeat('0', 64));
  new.hash := encode(sha256(convert_to(dm.audit_canonico(new), 'UTF8')), 'hex');
  return new;
end $$;
create trigger audit_encadenar before insert on dm.audit_log
  for each row execute function dm.trg_audit_encadenar();

create or replace function dm.trg_inmutable() returns trigger language plpgsql as $$
begin
  raise exception '% es inmutable: no se permite %', tg_table_name, tg_op using errcode = 'insufficient_privilege';
end $$;
create trigger audit_inmutable before update or delete on dm.audit_log
  for each row execute function dm.trg_inmutable();
create trigger audit_no_truncate before truncate on dm.audit_log
  for each statement execute function dm.trg_inmutable();

-- Única puerta de entrada al log: toma actor y empresa del contexto de la transacción.
create or replace function dm.auditar(p_accion text, p_objeto_tipo text, p_objeto_id uuid, p_detalle jsonb, p_ip text,
  p_empresa_id uuid default null, p_actor_tipo text default null, p_actor_id uuid default null)
returns void language plpgsql security definer set search_path = dm, public as $$
begin
  insert into dm.audit_log (empresa_id, actor_tipo, actor_id, accion, objeto_tipo, objeto_id, detalle, ip, prev_hash, hash)
  values (coalesce(p_empresa_id, dm.ctx_empresa()), coalesce(p_actor_tipo, dm.ctx_actor_tipo()), coalesce(p_actor_id, dm.ctx_actor_id()),
    p_accion, p_objeto_tipo, p_objeto_id, coalesce(p_detalle, '{}'), p_ip, '', '');
end $$;

create or replace function dm.verificar_cadena_auditoria() returns table (id bigint, ok boolean)
language sql stable security definer set search_path = dm, public as $$
  select a.id,
    a.hash = encode(sha256(convert_to(dm.audit_canonico(a), 'UTF8')), 'hex')
      and a.prev_hash = coalesce(lag(a.hash) over (order by a.id), repeat('0', 64))
  from dm.audit_log a order by a.id
$$;

-- Portal fiscalizador (DOC-01): siempre activo, credencial rotable, nunca borrable -------
create table dm.fiscalizador_accesos (
  empresa_id uuid primary key references dm.empresas(id),
  credencial_hash text not null,
  rotada_en timestamptz not null default now(),
  rotada_por uuid
);
create trigger fiscalizador_no_borrar before delete on dm.fiscalizador_accesos
  for each row execute function dm.trg_inmutable();
create trigger fiscalizador_no_truncate before truncate on dm.fiscalizador_accesos
  for each statement execute function dm.trg_inmutable();

-- Documentos (DOC-08) -------------------------------------------------------------------
create table dm.documentos (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references dm.empresas(id),
  tipo text not null check (tipo in ('entrega_epp', 'charla', 'consentimiento', 'papel_para_firma', 'papel_escaneado', 'ratificacion')),
  objeto_tipo text not null,
  objeto_id uuid not null,
  trabajador_id uuid references dm.trabajadores(id),
  folio text not null,
  storage_key text not null,
  sha256 text not null check (sha256 ~ '^[0-9a-f]{64}$'),
  bytes integer not null,
  creado_en timestamptz not null default now(),
  creado_por_tipo text not null,
  creado_por uuid,
  unique (empresa_id, storage_key)
);
create index on dm.documentos (empresa_id, creado_en);
create index on dm.documentos (empresa_id, trabajador_id);
create trigger documentos_inmutables before update or delete on dm.documentos
  for each row execute function dm.trg_inmutable();

-- Consentimiento (DOC-05, DOC-06) --------------------------------------------------------
create table dm.consentimientos (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references dm.empresas(id),
  trabajador_id uuid not null references dm.trabajadores(id),
  modalidad text not null check (modalidad in ('electronica', 'papel')),
  version_texto text not null,
  registrado_en timestamptz not null default now(),
  documento_id uuid references dm.documentos(id),
  revocado_en timestamptz
);
create unique index consentimiento_vigente on dm.consentimientos (trabajador_id) where revocado_en is null;

create or replace function dm.consentimiento_electronico(p_trabajador uuid) returns boolean language sql stable as $$
  select exists (select 1 from dm.consentimientos c
    where c.trabajador_id = p_trabajador and c.modalidad = 'electronica' and c.revocado_en is null)
$$;

-- EPP (EPP-01, EPP-02) ---------------------------------------------------------------------
create table dm.epp_catalogo (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references dm.empresas(id),
  nombre text not null,
  categoria text,
  activo boolean not null default true,
  unique (empresa_id, nombre)
);

create sequence dm.folio_seq;

create table dm.entregas_epp (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references dm.empresas(id),
  folio text not null,
  trabajador_id uuid not null references dm.trabajadores(id),
  entregado_por uuid not null references dm.usuarios(id),
  entregado_por_nombre text not null,
  obra text not null,
  fecha date not null,
  modalidad text not null check (modalidad in ('electronica', 'papel')),
  estado text not null default 'pendiente' check (estado in ('pendiente', 'firmada', 'rechazada', 'papel_pendiente', 'papel_registrada')),
  contenido_sha256 text not null,
  motivo_rechazo text,
  documento_id uuid references dm.documentos(id),
  creada_en timestamptz not null default now(),
  unique (empresa_id, folio)
);

create table dm.entrega_epp_items (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references dm.empresas(id),
  entrega_id uuid not null references dm.entregas_epp(id),
  epp_id uuid references dm.epp_catalogo(id),
  descripcion text not null,
  cantidad integer not null check (cantidad > 0)
);

-- Charlas (CHA-01..03). No hay columnas de horas: acreditan asistencia a la charla, no jornada.
create table dm.charlas (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references dm.empresas(id),
  folio text not null,
  tema text not null,
  contenido text,
  relator text,
  modalidad text not null check (modalidad in ('presencial', 'remota')),
  lugar text,
  obra text not null,
  fecha date not null,
  creada_por uuid not null references dm.usuarios(id),
  contenido_sha256 text not null,
  creada_en timestamptz not null default now(),
  unique (empresa_id, folio),
  constraint presencial_con_relator_y_lugar check (
    modalidad <> 'presencial' or (coalesce(trim(relator), '') <> '' and coalesce(trim(lugar), '') <> ''))
);

create table dm.charla_asistentes (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references dm.empresas(id),
  charla_id uuid not null references dm.charlas(id),
  trabajador_id uuid not null references dm.trabajadores(id),
  modalidad text not null check (modalidad in ('electronica', 'papel')),
  estado text not null default 'pendiente' check (estado in ('pendiente', 'firmada', 'rechazada', 'papel_pendiente', 'papel_registrada')),
  motivo_rechazo text,
  documento_id uuid references dm.documentos(id),
  unique (charla_id, trabajador_id)
);

-- Firmas (DOC-09, DOC-10) ------------------------------------------------------------------
create table dm.firmas (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references dm.empresas(id),
  trabajador_id uuid not null references dm.trabajadores(id),
  objeto_tipo text not null check (objeto_tipo in ('entrega_epp', 'charla_asistente', 'consentimiento', 'ratificacion')),
  objeto_id uuid not null,
  decision text not null check (decision in ('firma', 'rechazo')),
  contenido_sha256 text not null,
  firmado_en timestamptz not null default clock_timestamp(),
  ip text,
  user_agent text,
  metodo text not null check (metodo in ('clave_trabajador', 'proveedor_externo')),
  proveedor text,
  proveedor_evidencia jsonb,
  sello_hmac text not null
);
create index on dm.firmas (empresa_id, trabajador_id);

-- La firma solo la puede crear el propio trabajador autenticado. Ni la empresa ni el sistema.
create or replace function dm.trg_firma_del_trabajador() returns trigger language plpgsql as $$
begin
  if dm.ctx_actor_tipo() <> 'trabajador' or dm.ctx_actor_id() is distinct from new.trabajador_id then
    raise exception 'solo el propio trabajador puede firmar' using errcode = 'insufficient_privilege';
  end if;
  if new.objeto_tipo <> 'consentimiento' and new.decision = 'firma'
     and not dm.consentimiento_electronico(new.trabajador_id) then
    raise exception 'el trabajador no ha consentido la firma electronica' using errcode = 'check_violation';
  end if;
  return new;
end $$;
create trigger firma_del_trabajador before insert on dm.firmas
  for each row execute function dm.trg_firma_del_trabajador();
create trigger firmas_inmutables before update or delete on dm.firmas
  for each row execute function dm.trg_inmutable();

-- Asistencia (Res. Exenta 38): construida pero apagada ---------------------------------------
create table dm.marcaciones (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references dm.empresas(id),
  trabajador_id uuid not null references dm.trabajadores(id),
  tipo text not null check (tipo in ('entrada', 'salida', 'inicio_colacion', 'fin_colacion')),
  marcado_en timestamptz not null,
  zona_horaria text not null default 'America/Santiago',
  registrado_en timestamptz not null default now(),
  origen text not null check (origen in ('online', 'offline_sincronizada')),
  dispositivo text,
  codigo_verificacion text not null,
  corrige_a uuid references dm.marcaciones(id),
  motivo_correccion text,
  correccion_aceptada_en timestamptz,
  constraint correccion_con_motivo check (corrige_a is null or coalesce(trim(motivo_correccion), '') <> '')
);
create unique index marcacion_sin_duplicado on dm.marcaciones (trabajador_id, tipo, marcado_en) where corrige_a is null;

create or replace function dm.trg_asistencia_habilitada() returns trigger language plpgsql as $$
declare
  modo text := coalesce(nullif(current_setting('app.asistencia_modo', true), ''), 'apagado');
  e dm.empresas;
begin
  select * into e from dm.empresas where id = new.empresa_id;
  if modo = 'demo' and e.es_demo then
    return new;
  elsif modo = 'autorizado' and e.asistencia_autorizacion_dt is not null and e.asistencia_certificadora is not null then
    return new;
  end if;
  raise exception 'modulo de asistencia deshabilitado: requiere certificacion externa y autorizacion DT'
    using errcode = 'insufficient_privilege';
end $$;
create trigger asistencia_habilitada before insert on dm.marcaciones
  for each row execute function dm.trg_asistencia_habilitada();
-- ASI-04: nunca se borra ni se edita una marca; las correcciones son registros nuevos,
-- salvo registrar la aceptación del trabajador.
create or replace function dm.trg_marcacion_inmutable() returns trigger language plpgsql as $$
begin
  if tg_op = 'UPDATE' and (to_jsonb(new) - 'correccion_aceptada_en') = (to_jsonb(old) - 'correccion_aceptada_en')
     and old.correccion_aceptada_en is null and new.corrige_a is not null then
    return new;
  end if;
  raise exception 'marcaciones es inmutable' using errcode = 'insufficient_privilege';
end $$;
create trigger marcaciones_inmutables before update or delete on dm.marcaciones
  for each row execute function dm.trg_marcacion_inmutable();

-- RLS (SEG-01) ------------------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['usuarios', 'trabajadores', 'documentos', 'consentimientos', 'epp_catalogo',
    'entregas_epp', 'entrega_epp_items', 'charlas', 'charla_asistentes', 'firmas', 'marcaciones']
  loop
    execute format('alter table dm.%I enable row level security', t);
    execute format('create policy %I on dm.%I for select to dm_app using (empresa_id = dm.ctx_empresa())', t || '_leer', t);
    execute format('create policy %I on dm.%I for insert to dm_app with check (empresa_id = dm.ctx_empresa() and dm.ctx_puede_escribir())', t || '_insertar', t);
    execute format('create policy %I on dm.%I for update to dm_app using (empresa_id = dm.ctx_empresa() and dm.ctx_puede_escribir()) with check (empresa_id = dm.ctx_empresa())', t || '_actualizar', t);
    execute format('grant select, insert, update on dm.%I to dm_app', t);
  end loop;
end $$;

-- El trabajador solo ve lo suyo.
create policy trabajador_solo_lo_suyo on dm.trabajadores as restrictive for select to dm_app
  using (dm.ctx_actor_tipo() <> 'trabajador' or id = dm.ctx_actor_id());
create policy trabajador_solo_sus_documentos on dm.documentos as restrictive for select to dm_app
  using (dm.ctx_actor_tipo() <> 'trabajador' or trabajador_id = dm.ctx_actor_id());
create policy trabajador_solo_sus_firmas on dm.firmas as restrictive for select to dm_app
  using (dm.ctx_actor_tipo() <> 'trabajador' or trabajador_id = dm.ctx_actor_id());
create policy trabajador_solo_sus_entregas on dm.entregas_epp as restrictive for select to dm_app
  using (dm.ctx_actor_tipo() <> 'trabajador' or trabajador_id = dm.ctx_actor_id());
-- El trabajador no puede crear ni modificar entregas, charlas ni trabajadores, solo responder.
create policy trabajador_no_edita_trabajadores on dm.trabajadores as restrictive for update to dm_app
  using (dm.ctx_actor_tipo() <> 'trabajador' or id = dm.ctx_actor_id());
create policy solo_usuarios_crean_entregas on dm.entregas_epp as restrictive for insert to dm_app
  with check (dm.ctx_actor_tipo() in ('usuario', 'sistema'));
create policy solo_usuarios_crean_charlas on dm.charlas as restrictive for insert to dm_app
  with check (dm.ctx_actor_tipo() in ('usuario', 'sistema'));
create policy usuarios_no_visibles_al_trabajador on dm.usuarios as restrictive for select to dm_app
  using (dm.ctx_actor_tipo() <> 'trabajador');
create policy trabajador_solo_su_asistencia on dm.charla_asistentes as restrictive for select to dm_app
  using (dm.ctx_actor_tipo() <> 'trabajador' or trabajador_id = dm.ctx_actor_id());
create policy trabajador_responde_solo_lo_suyo on dm.entregas_epp as restrictive for update to dm_app
  using (dm.ctx_actor_tipo() <> 'trabajador' or trabajador_id = dm.ctx_actor_id());
create policy trabajador_responde_solo_su_asistencia on dm.charla_asistentes as restrictive for update to dm_app
  using (dm.ctx_actor_tipo() <> 'trabajador' or trabajador_id = dm.ctx_actor_id());
create policy trabajador_solo_sus_marcaciones on dm.marcaciones as restrictive for select to dm_app
  using (dm.ctx_actor_tipo() <> 'trabajador' or trabajador_id = dm.ctx_actor_id());

-- Tablas de la empresa y del portal: lectura de la propia empresa
alter table dm.empresas enable row level security;
create policy empresas_leer on dm.empresas for select to dm_app using (id = dm.ctx_empresa());
grant select on dm.empresas to dm_app;

alter table dm.fiscalizador_accesos enable row level security;
-- La credencial (hash) no se expone por SELECT; la rotación pasa por una función.
grant select (empresa_id, rotada_en, rotada_por) on dm.fiscalizador_accesos to dm_app;
create policy fiscalizador_leer on dm.fiscalizador_accesos for select to dm_app using (empresa_id = dm.ctx_empresa());

alter table dm.audit_log enable row level security;
create policy audit_leer on dm.audit_log for select to dm_app
  using (empresa_id = dm.ctx_empresa() and dm.ctx_actor_tipo() in ('usuario', 'fiscalizador'));
grant select on dm.audit_log to dm_app;
-- Sin INSERT directo: solo dm.auditar(). Sin UPDATE/DELETE para nadie.
revoke update, delete, truncate on dm.audit_log from public;

grant usage on sequence dm.folio_seq to dm_app;
grant execute on function dm.auditar(text, text, uuid, jsonb, text, uuid, text, uuid) to dm_app;

-- Sesiones y autenticación: tablas cerradas, acceso vía funciones SECURITY DEFINER ------------
revoke all on dm.sesiones from public;

create or replace function dm.auth_usuario(p_email text)
returns table (id uuid, empresa_id uuid, rol text, password_hash text, activo boolean)
language sql stable security definer set search_path = dm, public as $$
  select u.id, u.empresa_id, u.rol, u.password_hash, u.activo from dm.usuarios u where lower(u.email) = lower(p_email)
$$;

create or replace function dm.auth_trabajador(p_rut_empresa text, p_rut text)
returns table (id uuid, empresa_id uuid, clave_hash text, activo boolean)
language sql stable security definer set search_path = dm, public as $$
  select t.id, t.empresa_id, t.clave_hash, t.activo from dm.trabajadores t
  join dm.empresas e on e.id = t.empresa_id
  where e.rut = p_rut_empresa and t.rut = p_rut
$$;

create or replace function dm.auth_fiscalizador(p_rut_empresa text)
returns table (empresa_id uuid, credencial_hash text)
language sql stable security definer set search_path = dm, public as $$
  select f.empresa_id, f.credencial_hash from dm.fiscalizador_accesos f
  join dm.empresas e on e.id = f.empresa_id where e.rut = p_rut_empresa
$$;

create or replace function dm.auth_enrolamiento(p_token_hash text)
returns table (id uuid, empresa_id uuid, expira timestamptz)
language sql stable security definer set search_path = dm, public as $$
  select t.id, t.empresa_id, t.enrolamiento_expira from dm.trabajadores t where t.enrolamiento_token_hash = p_token_hash
$$;

create or replace function dm.sesion_crear(p_token_hash text, p_actor_tipo text, p_actor_id uuid, p_empresa uuid, p_rol text, p_ip text, p_ttl interval)
returns uuid language sql security definer set search_path = dm, public as $$
  insert into dm.sesiones (token_hash, actor_tipo, actor_id, empresa_id, rol, ip, expira_en)
  values (p_token_hash, p_actor_tipo, p_actor_id, p_empresa, p_rol, p_ip, now() + p_ttl) returning id
$$;

create or replace function dm.sesion_buscar(p_token_hash text)
returns table (id uuid, actor_tipo text, actor_id uuid, empresa_id uuid, rol text)
language sql stable security definer set search_path = dm, public as $$
  select s.id, s.actor_tipo, s.actor_id, s.empresa_id, s.rol from dm.sesiones s
  where s.token_hash = p_token_hash and s.revocada_en is null and s.expira_en > now()
$$;

create or replace function dm.sesion_revocar(p_token_hash text) returns void
language sql security definer set search_path = dm, public as $$
  update dm.sesiones set revocada_en = now() where token_hash = p_token_hash and revocada_en is null
$$;

-- Rotar (nunca desactivar) la credencial del fiscalizador. Solo admin de la empresa.
create or replace function dm.fiscalizador_rotar(p_credencial_hash text) returns void
language plpgsql security definer set search_path = dm, public as $$
begin
  if dm.ctx_actor_tipo() <> 'usuario' or dm.ctx_rol() <> 'admin' then
    raise exception 'solo un administrador puede rotar la credencial' using errcode = 'insufficient_privilege';
  end if;
  insert into dm.fiscalizador_accesos (empresa_id, credencial_hash, rotada_por)
  values (dm.ctx_empresa(), p_credencial_hash, dm.ctx_actor_id())
  on conflict (empresa_id) do update set credencial_hash = excluded.credencial_hash, rotada_en = now(), rotada_por = excluded.rotada_por;
end $$;

-- Crear empresa (alta) con acceso de fiscalizador inicial: función de plataforma.
create or replace function dm.empresa_crear(p_rut text, p_razon_social text, p_dominios text[], p_es_demo boolean, p_credencial_hash text)
returns uuid language plpgsql security definer set search_path = dm, public as $$
declare v_id uuid;
begin
  insert into dm.empresas (rut, razon_social, dominios_corporativos, es_demo)
  values (p_rut, p_razon_social, coalesce(p_dominios, '{}'), coalesce(p_es_demo, false)) returning id into v_id;
  insert into dm.fiscalizador_accesos (empresa_id, credencial_hash) values (v_id, p_credencial_hash);
  return v_id;
end $$;

grant execute on all functions in schema dm to dm_app;
revoke execute on function dm.empresa_crear(text, text, text[], boolean, text) from public, dm_app;
revoke execute on function dm.verificar_cadena_auditoria() from public, dm_app;
