-- Ficha "Control de EPP" (la hoja que se usa hoy en obra): datos del trabajador, elemento,
-- fecha de entrega, firma del trabajador, fecha de devolución, recepción en bodega y observaciones.

alter table dm.trabajadores
  add column fecha_ingreso date,
  add column fecha_salida date;

alter table dm.entrega_epp_items add column observacion text;

-- Elementos de la hoja de papel, como catálogo inicial de cada empresa.
create or replace function dm.epp_catalogo_inicial(p_empresa uuid) returns void language sql as $$
  insert into dm.epp_catalogo (empresa_id, nombre, categoria)
  select p_empresa, n, 'Básico'
  from unnest(array['Casco', 'Guantes', 'Antiparra', 'Zapatos de seguridad', 'Tapón auditivo', 'Arnés', 'Mascarilla']) as n
  on conflict (empresa_id, nombre) do nothing
$$;
select dm.epp_catalogo_inicial(id) from dm.empresas;

-- Devolución de un elemento: la registra bodega (usuario de la empresa) a su nombre. Solo se agrega, nunca se edita.
create table dm.devoluciones_epp (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references dm.empresas(id),
  item_id uuid not null unique references dm.entrega_epp_items(id),
  fecha date not null,
  recibido_por uuid not null references dm.usuarios(id),
  recibido_por_nombre text not null,
  observacion text,
  creada_en timestamptz not null default now()
);
create trigger devoluciones_inmutables before update or delete on dm.devoluciones_epp
  for each row execute function dm.trg_inmutable();

alter table dm.devoluciones_epp enable row level security;
create policy devoluciones_leer on dm.devoluciones_epp for select to dm_app using (empresa_id = dm.ctx_empresa());
create policy devoluciones_insertar on dm.devoluciones_epp for insert to dm_app
  with check (empresa_id = dm.ctx_empresa() and dm.ctx_actor_tipo() = 'usuario' and recibido_por = dm.ctx_actor_id());
grant select, insert on dm.devoluciones_epp to dm_app;

-- El trabajador solo ve los elementos y devoluciones de sus propias entregas.
create policy trabajador_solo_sus_items on dm.entrega_epp_items as restrictive for select to dm_app
  using (dm.ctx_actor_tipo() <> 'trabajador'
         or exists (select 1 from dm.entregas_epp e where e.id = entrega_id and e.trabajador_id = dm.ctx_actor_id()));
create policy trabajador_solo_sus_devoluciones on dm.devoluciones_epp as restrictive for select to dm_app
  using (dm.ctx_actor_tipo() <> 'trabajador'
         or exists (select 1 from dm.entrega_epp_items i join dm.entregas_epp e on e.id = i.entrega_id
                    where i.id = item_id and e.trabajador_id = dm.ctx_actor_id()));
-- Los elementos de una entrega no cambian después de creada.
create trigger entrega_items_inmutables before update on dm.entrega_epp_items
  for each row execute function dm.trg_inmutable();

revoke execute on function dm.epp_catalogo_inicial(uuid) from public, dm_app;
