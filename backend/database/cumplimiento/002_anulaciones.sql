-- Registros de charlas y entregas de EPP: nunca se borran. Solo se anulan, con motivo y auditoría.
-- Lo firmado (documentos, firmas) ya es inmutable desde 001; esto protege también el registro origen.

alter table dm.charlas
  add column anulada_en timestamptz,
  add column anulada_por uuid references dm.usuarios(id),
  add column motivo_anulacion text;

alter table dm.entregas_epp
  add column anulada_en timestamptz,
  add column anulada_por uuid references dm.usuarios(id),
  add column motivo_anulacion text;

create or replace function dm.trg_anulacion_valida() returns trigger language plpgsql as $$
begin
  if old.anulada_en is not null then
    raise exception 'El registro % está anulado y no se puede modificar', old.folio using errcode = '42501';
  end if;
  if new.anulada_en is not null then
    if coalesce(length(trim(new.motivo_anulacion)), 0) < 5 then
      raise exception 'La anulación requiere un motivo' using errcode = '23514';
    end if;
    if new.anulada_por is distinct from dm.ctx_actor_id() or dm.ctx_actor_tipo() <> 'usuario' then
      raise exception 'Solo un usuario de la empresa puede anular, a su nombre' using errcode = '42501';
    end if;
  end if;
  return new;
end $$;

-- Contenido de la charla: fijo desde su creación (su hash es lo que firman los trabajadores).
create or replace function dm.trg_charla_contenido_fijo() returns trigger language plpgsql as $$
begin
  if (new.empresa_id, new.folio, new.tema, new.contenido, new.relator, new.modalidad, new.lugar, new.obra, new.fecha,
      new.creada_por, new.contenido_sha256, new.creada_en)
     is distinct from
     (old.empresa_id, old.folio, old.tema, old.contenido, old.relator, old.modalidad, old.lugar, old.obra, old.fecha,
      old.creada_por, old.contenido_sha256, old.creada_en) then
    raise exception 'El contenido de una charla no se puede modificar; anúlala y crea otra' using errcode = '42501';
  end if;
  return new;
end $$;

create or replace function dm.trg_entrega_contenido_fijo() returns trigger language plpgsql as $$
begin
  if (new.empresa_id, new.folio, new.trabajador_id, new.entregado_por, new.entregado_por_nombre, new.obra, new.fecha,
      new.contenido_sha256, new.creada_en)
     is distinct from
     (old.empresa_id, old.folio, old.trabajador_id, old.entregado_por, old.entregado_por_nombre, old.obra, old.fecha,
      old.contenido_sha256, old.creada_en) then
    raise exception 'El contenido de una entrega de EPP no se puede modificar; anúlala y registra otra' using errcode = '42501';
  end if;
  return new;
end $$;

create trigger charla_contenido_fijo before update on dm.charlas
  for each row execute function dm.trg_charla_contenido_fijo();
create trigger charla_anulacion before update on dm.charlas
  for each row execute function dm.trg_anulacion_valida();
create trigger entrega_contenido_fijo before update on dm.entregas_epp
  for each row execute function dm.trg_entrega_contenido_fijo();
create trigger entrega_anulacion before update on dm.entregas_epp
  for each row execute function dm.trg_anulacion_valida();

-- Una asistencia o entrega de una charla/entrega anulada no se puede firmar.
create or replace function dm.trg_asistente_no_anulada() returns trigger language plpgsql as $$
begin
  if exists (select 1 from dm.charlas c where c.id = new.charla_id and c.anulada_en is not null) then
    raise exception 'La charla está anulada' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger asistente_no_anulada before insert or update on dm.charla_asistentes
  for each row execute function dm.trg_asistente_no_anulada();

-- Sin borrado físico (además de que dm_app no tiene permiso DELETE).
create trigger charlas_no_borrar before delete on dm.charlas for each row execute function dm.trg_inmutable();
create trigger charla_asistentes_no_borrar before delete on dm.charla_asistentes for each row execute function dm.trg_inmutable();
create trigger entregas_no_borrar before delete on dm.entregas_epp for each row execute function dm.trg_inmutable();
create trigger entrega_items_no_borrar before delete on dm.entrega_epp_items for each row execute function dm.trg_inmutable();
create trigger charlas_no_truncate before truncate on dm.charlas for each statement execute function dm.trg_inmutable();
create trigger entregas_no_truncate before truncate on dm.entregas_epp for each statement execute function dm.trg_inmutable();
