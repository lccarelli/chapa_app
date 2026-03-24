-- Migración 002: Campos de cita y ficha técnica del trabajo
-- Aplicar en: Supabase Dashboard → SQL Editor
-- Descripción: Extiende la tabla jobs con datos propios de un taller de chapa y pintura.
--   - Cita acordada con el cliente (fecha y hora)
--   - Tipo de trabajo (chapa, pintura, vidrios, etc.)
--   - Zonas del vehículo afectadas (array)
--   - Si es un siniestro de seguro
--   - Prioridad (normal / urgente)
--   - Fecha estimada de entrega

alter table jobs
  add column if not exists appointment_at     timestamptz,
  add column if not exists work_type          text
    check (work_type in ('chapa', 'pintura', 'chapa_y_pintura', 'vidrios', 'detailing', 'otro')),
  add column if not exists affected_zones     text[],
  add column if not exists is_insurance_claim boolean not null default false,
  add column if not exists priority           text not null default 'normal'
    check (priority in ('normal', 'urgente')),
  add column if not exists estimated_delivery date;

comment on column jobs.appointment_at     is 'Fecha y hora de la cita acordada con el cliente';
comment on column jobs.work_type          is 'Tipo de trabajo: chapa, pintura, chapa_y_pintura, vidrios, detailing, otro';
comment on column jobs.affected_zones     is 'Partes del vehículo afectadas, ej: {paragolpes_delantero, puerta_trasera_izquierda}';
comment on column jobs.is_insurance_claim is 'Indica si el trabajo es un siniestro de seguro';
comment on column jobs.priority           is 'Prioridad del trabajo: normal o urgente';
comment on column jobs.estimated_delivery is 'Fecha estimada de entrega del vehículo al cliente';
