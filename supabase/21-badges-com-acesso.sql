-- =====================================================================
-- 21 - BADGES: SO PARA QUEM TEVE ACESSO, E COM O NOME DA FORMACAO DA TURMA
-- =====================================================================
-- Correr uma vez no SQL Editor do Supabase. Pode correr-se de novo sem
-- estragar nada.
--
-- PORQUE
-- 1) A lista dos badges trazia a turma inteira - toda a gente com email.
--    Numa formacao curta (Turismo de Portugal) so uma parte recebe o login,
--    e ninguem entrega trabalho: nao ha tempo. A lista passa a mostrar quem
--    TEVE ACESSO a app:
--      - recebeu o login (utilizadores.convite_em, o criterio principal);
--      - ou entrou na app (tem sessao aberta - o registo apaga-se ao sair,
--        por isso e so uma rede);
--      - ou entregou trabalho (submissoes).
--    A rede existe por causa das turmas antigas do IEFP, cujos logins foram
--    enviados antes de o Repo guardar a data do convite.
--    Os outros nao desaparecem: o ecra mostra-os a parte, recolhidos, para
--    o caso de alguem ter recebido o acesso por outra via.
--
-- 2) O badge so e gerado para quem tem acesso. Antes nascia um para cada
--    formando da turma, so por se abrir o ecra.
--
-- 3) Cada turma pode ter o seu nome de formacao no badge. Todos saiam com
--    "Formação prática em CRM" / "Administração de CRM & RGPD" - certo para o
--    IEFP, errado para uma formacao de outra entidade. Mudar o nome atualiza
--    os badges da turma AINDA POR ENVIAR; os ja enviados ficam como foram.
--
-- Nao se toca no repo_selos nem no repo_selos_preparar: vivem no SQL do
-- projeto antigo e o iefpcrm ainda os le. Tudo o que e novo e funcao nova.
-- Nenhuma tabela nova: so duas colunas numa que ja existe (sem GRANT novo).
-- =====================================================================

alter table public.repo_turmas add column if not exists badge_curso    text;
alter table public.repo_turmas add column if not exists badge_formacao text;

-- ---------------------------------------------------------------------
-- Teve acesso? Devolve o porque ('convite' | 'entregou' | 'entrou') ou null.
-- ---------------------------------------------------------------------
create or replace function public._badge_acesso(p_user uuid)
returns text language sql stable security definer set search_path = public as $$
  select case
    when (select u.convite_em from utilizadores u where u.id = p_user) is not null then 'convite'
    when exists (select 1 from submissoes s where s.user_id = p_user)              then 'entregou'
    when exists (select 1 from sessoes s where s.user_id = p_user)                 then 'entrou'
  end;
$$;
revoke all on function public._badge_acesso(uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------------
-- O motor de emissao, partilhado. p_user nulo = todos os que tem acesso;
-- p_user dado = so essa pessoa (o "Gerar badge" de quem esta a parte).
-- ---------------------------------------------------------------------
create or replace function public._badges_emitir(p_repo_turma_id uuid, p_user uuid)
returns int language plpgsql security definer set search_path = public as $$
declare rt public.repo_turmas; v_sess uuid; v_ctx text; v_mes text;
        r record; v_novos int := 0;
        meses text[] := array['janeiro','fevereiro','março','abril','maio','junho',
                              'julho','agosto','setembro','outubro','novembro','dezembro'];
begin
  select * into rt from repo_turmas where id = p_repo_turma_id;
  if rt.id is null then raise exception 'NAO_ENCONTRADO'; end if;

  select id into v_sess from repo_sessoes
   where repo_turma_id = rt.id and tipo = 'badge' limit 1;
  if v_sess is null then raise exception 'SEM_SESSAO'; end if;

  -- "Turma 12345678 · IEFP" - o nome da escola fica gravado como esta hoje
  select 'Turma ' || t.codigo || coalesce(' · ' || e.nome, '')
    into v_ctx
    from turmas t left join espacos e on e.id = t.espaco_id
   where t.id = rt.turma_id;

  v_mes := meses[extract(month from current_date)::int] || ' de ' ||
           extract(year from current_date)::text;

  for r in
    select u.id, trim(coalesce(u.nome,'') || ' ' || coalesce(u.apelido,'')) as nome,
           -- o patamar da ultima entrega: nivel 0 e 1 nao dao estrela (o
           -- badge ja e o piso), e dai em diante uma por patamar.
           greatest(0, coalesce((
             select (sb.payload->'mapa'->>'nivel')::int
               from submissoes sb
              where sb.user_id = u.id
              order by sb.criado_em desc limit 1), 1) - 1) as estrelas
      from utilizadores u
     where u.turma_id = rt.turma_id and u.papel = 'Formando'
       and (case when p_user is null then _badge_acesso(u.id) is not null
                 else u.id = p_user end)
       and not exists (select 1 from badges b where b.user_id = u.id)
  loop
    insert into badges(codigo, user_id, nome, mes, contexto, estrelas, curso, formacao)
      values (_badge_codigo(), r.id, nullif(r.nome,''), v_mes, coalesce(v_ctx,''), r.estrelas,
              coalesce(nullif(trim(rt.badge_curso),''),    'Formação prática em CRM'),
              coalesce(nullif(trim(rt.badge_formacao),''), 'Administração de CRM & RGPD'));
    v_novos := v_novos + 1;
  end loop;

  -- o Repo envia o que estiver em repo_acessos.destino
  update repo_acessos a
     set destino = 'https://crm.cr0x.org/b/?c=' || b.codigo
    from badges b
   where a.sessao_id = v_sess and a.user_id = b.user_id
     and coalesce(a.destino,'') = '';

  return v_novos;
end $$;
revoke all on function public._badges_emitir(uuid, uuid) from public, anon, authenticated;

-- A de sempre (07), agora so para quem teve acesso. Mesma assinatura e mesmo
-- retorno: o ecra chama-a ao abrir, como antes.
create or replace function public.badges_emitir(p_token uuid, p_repo_turma_id uuid)
returns json language plpgsql security definer set search_path = public as $$
begin
  perform _repo_root(p_token);
  return json_build_object('ok', true, 'novos', _badges_emitir(p_repo_turma_id, null));
end $$;
revoke all on function public.badges_emitir(uuid, uuid) from public, anon;
grant execute on function public.badges_emitir(uuid, uuid) to anon, authenticated;

-- Uma pessoa so, de quem esta a parte (sem login registado).
create or replace function public.badge_emitir_um(p_token uuid, p_repo_turma_id uuid, p_user_id uuid)
returns json language plpgsql security definer set search_path = public as $$
declare v int;
begin
  perform _repo_root(p_token);
  if not exists (select 1 from utilizadores u join repo_turmas rt on rt.turma_id = u.turma_id
                  where u.id = p_user_id and rt.id = p_repo_turma_id and u.papel = 'Formando')
  then raise exception 'NAO_ENCONTRADO'; end if;
  v := _badges_emitir(p_repo_turma_id, p_user_id);
  return json_build_object('ok', true, 'novos', v);
end $$;
revoke all on function public.badge_emitir_um(uuid, uuid, uuid) from public, anon;
grant execute on function public.badge_emitir_um(uuid, uuid, uuid) to anon, authenticated;

-- ---------------------------------------------------------------------
-- A lista do ecra: o mesmo que o repo_selos, mais o "porque tem acesso",
-- e o nome da formacao da turma.
-- ---------------------------------------------------------------------
create or replace function public.badges_lista(p_token uuid, p_repo_turma_id uuid)
returns json language plpgsql security definer set search_path = public as $$
declare rt public.repo_turmas; v_sess uuid;
begin
  perform _repo_root(p_token);
  select * into rt from repo_turmas where id = p_repo_turma_id;
  if rt.id is null then raise exception 'NAO_ENCONTRADO'; end if;
  select id into v_sess from repo_sessoes
   where repo_turma_id = rt.id and tipo = 'badge' limit 1;

  return json_build_object(
    'curso', rt.badge_curso, 'formacao', rt.badge_formacao,
    'lista', coalesce((
      select json_agg(x order by x.ord_nome, x.ord_apelido)
        from (select a.id as acesso_id, u.id as user_id,
                     trim(coalesce(u.nome,'')||' '||coalesce(u.apelido,'')) as nome,
                     u.username, a.email, a.destino, a.enviado_em, a.erro,
                     a.cliques, a.ultimo_clique, a.bloqueado,
                     _badge_acesso(u.id) as acesso,
                     u.nome as ord_nome, u.apelido as ord_apelido
                from repo_acessos a
                join utilizadores u on u.id = a.user_id
               where a.sessao_id = v_sess) x), '[]'::json));
end $$;
revoke all on function public.badges_lista(uuid, uuid) from public, anon;
grant execute on function public.badges_lista(uuid, uuid) to anon, authenticated;

-- ---------------------------------------------------------------------
-- O nome da formacao da turma. Vazio = volta ao de sempre.
-- Atualiza os badges da turma ainda por enviar; os enviados nao mudam
-- (a pessoa ja tem o link, e a pagina estatica dela ja foi escrita).
-- ---------------------------------------------------------------------
create or replace function public.badges_curso_gravar(p_token uuid, p_repo_turma_id uuid,
                                                      p_curso text, p_formacao text)
returns json language plpgsql security definer set search_path = public as $$
declare rt public.repo_turmas; v_sess uuid; v_mud int; v_env int;
        v_c text := nullif(trim(coalesce(p_curso,'')),'');
        v_f text := nullif(trim(coalesce(p_formacao,'')),'');
begin
  perform _repo_root(p_token);
  select * into rt from repo_turmas where id = p_repo_turma_id;
  if rt.id is null then raise exception 'NAO_ENCONTRADO'; end if;
  if length(coalesce(v_c,'')) > 120 or length(coalesce(v_f,'')) > 160 then raise exception 'NOME_LONGO'; end if;

  update repo_turmas set badge_curso = v_c, badge_formacao = v_f where id = rt.id;

  select id into v_sess from repo_sessoes
   where repo_turma_id = rt.id and tipo = 'badge' limit 1;

  update badges b
     set curso    = coalesce(v_c, 'Formação prática em CRM'),
         formacao = coalesce(v_f, 'Administração de CRM & RGPD')
    from utilizadores u
   where u.id = b.user_id and u.turma_id = rt.turma_id
     and not exists (select 1 from repo_acessos a
                      where a.sessao_id = v_sess and a.user_id = b.user_id
                        and a.enviado_em is not null);
  get diagnostics v_mud = row_count;

  select count(*) into v_env from repo_acessos a
   where a.sessao_id = v_sess and a.enviado_em is not null;

  return json_build_object('ok', true, 'mudados', v_mud, 'enviados', v_env);
end $$;
revoke all on function public.badges_curso_gravar(uuid, uuid, text, text) from public, anon;
grant execute on function public.badges_curso_gravar(uuid, uuid, text, text) to anon, authenticated;

notify pgrst, 'reload schema';

-- ---------------------------------------------------------------------
-- Conferir (depois de correr): quantos tem acesso na turma do Turismo
-- ---------------------------------------------------------------------
--   select coalesce(public._badge_acesso(u.id), '(sem acesso)') as acesso, count(*)
--     from utilizadores u join turmas t on t.id = u.turma_id
--    where t.codigo = '3GESMKTCRM1826' and u.papel = 'Formando'
--    group by 1 order by 1;
