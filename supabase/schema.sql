-- =====================================================================
-- Formação em Neuromodulação com tDCS — banco de matrículas (Supabase)
-- Rode este arquivo inteiro no SQL Editor do Supabase (uma vez).
-- Público (chave anon): só ENVIA matrícula e diploma.
-- Administradores (logados e cadastrados em public.admins): leem e editam.
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------- Administradores ----------
create table if not exists public.admins (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  email      text,
  created_at timestamptz not null default now()
);
alter table public.admins enable row level security;

drop policy if exists "admin ve o proprio registro" on public.admins;
create policy "admin ve o proprio registro" on public.admins
  for select to authenticated using (user_id = auth.uid());

create or replace function public.is_admin()
returns boolean
language sql stable security definer
set search_path = public
as $$
  select exists (select 1 from public.admins where user_id = auth.uid());
$$;
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to authenticated;

-- ---------- Matrículas ----------
create table if not exists public.matriculas (
  id                uuid primary key default gen_random_uuid(),
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  turma             text not null default 'Janeiro 2027 — 23·24 e 30·31/01 — Auditório do Hospital Jayme da Fonte',

  -- dados pessoais
  nome              text not null check (char_length(nome) between 3 and 160),
  nome_certificado  text not null check (char_length(nome_certificado) between 3 and 160),
  cpf               text not null check (cpf ~ '^[0-9]{11}$'),
  data_nascimento   date not null,

  -- contato
  email             text not null check (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  whatsapp          text not null check (char_length(whatsapp) between 10 and 20),

  -- endereço
  cep               text not null check (cep ~ '^[0-9]{8}$'),
  logradouro        text not null,
  numero            text not null,
  complemento       text,
  bairro            text not null,
  cidade            text not null,
  uf                text not null check (uf ~ '^[A-Z]{2}$'),

  -- formação
  formacao          text not null,            -- curso de graduação na área da saúde
  instituicao       text not null,
  ano_conclusao     int  not null check (ano_conclusao between 1950 and 2100),
  diploma_path      text not null,            -- caminho do arquivo no bucket 'diplomas'

  aceite_lgpd       boolean not null check (aceite_lgpd = true),

  -- controle interno (só administradores alteram)
  status            text not null default 'pendente'
                      check (status in ('pendente','confirmada','cancelada')),
  pagamento_status  text not null default 'pendente'
                      check (pagamento_status in ('pendente','pago','isento','estornado')),
  pagamento_valor   numeric(10,2),
  pagamento_forma   text,
  pagamento_data    date,
  observacoes       text
);

create unique index if not exists matriculas_cpf_turma_uniq on public.matriculas (cpf, turma);
create index if not exists matriculas_created_idx on public.matriculas (created_at desc);

create or replace function public.tg_set_updated_at()
returns trigger language plpgsql
set search_path = public
as $$
begin new.updated_at = now(); return new; end $$;

drop trigger if exists matriculas_updated_at on public.matriculas;
create trigger matriculas_updated_at before update on public.matriculas
  for each row execute function public.tg_set_updated_at();

alter table public.matriculas enable row level security;

-- público envia matrícula, sem poder marcar pagamento/status
drop policy if exists "publico envia matricula" on public.matriculas;
create policy "publico envia matricula" on public.matriculas
  for insert to anon, authenticated
  with check (
    status = 'pendente'
    and pagamento_status = 'pendente'
    and pagamento_valor is null
    and pagamento_forma is null
    and pagamento_data  is null
    and observacoes     is null
  );

drop policy if exists "admin le matriculas" on public.matriculas;
create policy "admin le matriculas" on public.matriculas
  for select to authenticated using (public.is_admin());

drop policy if exists "admin edita matriculas" on public.matriculas;
create policy "admin edita matriculas" on public.matriculas
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "admin exclui matriculas" on public.matriculas;
create policy "admin exclui matriculas" on public.matriculas
  for delete to authenticated using (public.is_admin());

revoke all on public.matriculas from anon;
grant insert on public.matriculas to anon;
revoke all on public.admins from anon;
grant select, insert, update, delete on public.matriculas to authenticated;

-- ---------- Diplomas (Storage, bucket privado) ----------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('diplomas', 'diplomas', false, 10485760, array['application/pdf','image/jpeg','image/png'])
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "publico envia diploma" on storage.objects;
create policy "publico envia diploma" on storage.objects
  for insert to anon, authenticated
  with check (bucket_id = 'diplomas');

drop policy if exists "admin le diplomas" on storage.objects;
create policy "admin le diplomas" on storage.objects
  for select to authenticated
  using (bucket_id = 'diplomas' and public.is_admin());

drop policy if exists "admin exclui diplomas" on storage.objects;
create policy "admin exclui diplomas" on storage.objects
  for delete to authenticated
  using (bucket_id = 'diplomas' and public.is_admin());

-- ---------- Primeiro administrador ----------
-- 1) Crie o usuário em Authentication → Users → Add user (e-mail + senha).
-- 2) Rode a linha abaixo trocando o e-mail:
-- insert into public.admins (user_id, email)
--   select id, email from auth.users where email = 'contato@richardescaula.com.br'
--   on conflict do nothing;
