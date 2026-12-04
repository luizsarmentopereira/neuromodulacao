# Formação em Neuromodulação com tDCS: site e matrículas

Estrutura do repositório:

| Caminho | O que é |
|---|---|
| `index.html` | Landing page (formulário de interesse → e-mail via FormSubmit) |
| `matricula/index.html` | Página de matrícula (grava no Supabase + diploma no Storage) |
| `admin/index.html` | Painel da equipe (login, alunos, pagamentos, exportação CSV) |
| `supabase/schema.sql` | Banco de dados: tabelas, segurança (RLS) e bucket de diplomas |

## Configuração do Supabase (uma vez)
1. Crie um projeto em supabase.com (plano gratuito).
2. **SQL Editor → New query**: cole todo o `supabase/schema.sql` e clique em **Run**.
3. **Authentication → Sign In / Providers → Email**: desative **Allow new users to sign up**.
4. **Authentication → Users → Add user**: crie o acesso da equipe (e-mail + senha, marque *Auto Confirm User*).
5. No SQL Editor, libere esse usuário como administrador:
   `insert into public.admins (user_id, email) select id, email from auth.users where email = 'SEU-EMAIL' on conflict do nothing;`
6. **Authentication → URL Configuration**: em *Site URL* coloque `https://luizsarmentopereira.github.io/neuromodulacao/admin/`
   e adicione a mesma URL em *Redirect URLs* (para o "Esqueci minha senha").
7. **Project Settings → API**: copie a *Project URL* e a chave *anon public* e coloque nas duas páginas
   (`SUPABASE_URL` e `SUPABASE_ANON_KEY`, no início do último `<script>` de `matricula/index.html` e `admin/index.html`).
   A chave anon é pública por natureza; a segurança vem das regras RLS do `schema.sql`.
   **Nunca** coloque a chave `service_role` nas páginas.

## Endereços
- Landing: https://luizsarmentopereira.github.io/neuromodulacao/
- Matrícula: https://luizsarmentopereira.github.io/neuromodulacao/matricula/
- Painel: https://luizsarmentopereira.github.io/neuromodulacao/admin/
