-- Base de registros del formulario de /diagnostico (Supabase pymetrics-v3-prod).
-- PENDIENTE: se aplica solo con el OK de Lenrik. Hasta entonces el formulario
-- muestra un error y ofrece WhatsApp.
create schema if not exists marketing;
revoke all on schema marketing from public, anon, authenticated;

create table marketing.leads_landing (
  id bigint generated always as identity primary key,
  creado_en timestamptz not null default now(),
  nombre text not null check (char_length(nombre) between 2 and 80),
  local text not null check (char_length(local) between 2 and 120),
  whatsapp text not null check (whatsapp ~ '^[0-9+() -]{8,20}$'),
  cantidad_locales text check (cantidad_locales in ('1','2-3','4+')),
  origen text check (char_length(origen) <= 200),
  pagina text check (char_length(pagina) <= 200)
);
alter table marketing.leads_landing enable row level security;
revoke all on marketing.leads_landing from public, anon, authenticated;

-- Única puerta pública: inserta un registro y no permite leer nada.
create or replace function public.registrar_lead_landing(
  p_nombre text, p_local text, p_whatsapp text,
  p_cantidad_locales text default null, p_origen text default null, p_pagina text default null
) returns boolean
language plpgsql security definer set search_path = '' as $$
declare v_wa text := regexp_replace(coalesce(p_whatsapp,''), '[^0-9+() -]', '', 'g');
begin
  if (select count(*) from marketing.leads_landing
      where whatsapp = v_wa and creado_en > now() - interval '1 day') >= 3 then
    return false;
  end if;
  insert into marketing.leads_landing (nombre, local, whatsapp, cantidad_locales, origen, pagina)
  values (trim(p_nombre), trim(p_local), v_wa, nullif(p_cantidad_locales,''), left(p_origen,200), left(p_pagina,200));
  return true;
end $$;
revoke all on function public.registrar_lead_landing(text,text,text,text,text,text) from public;
grant execute on function public.registrar_lead_landing(text,text,text,text,text,text) to anon;
