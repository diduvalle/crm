-- =====================================================================
--  CRM - O MÍNIMO ESPERADO NAS PERGUNTAS DE DESENVOLVIMENTO
-- =====================================================================
--  As perguntas abertas não se corrigem sozinhas, mas o critério existe
--  na cabeça de quem corrige. Passa a ficar escrito ao lado da pergunta:
--  os tópicos sem os quais a resposta não está completa.
--
--  Serve duas coisas: sai na chave de correção em PDF (o documento que
--  vai para a orientação) e dá, na janela de correção, uma SUGESTÃO de
--  pontuação - quantos tópicos a resposta cobre. A nota continua a ser
--  dada à mão; a sugestão é só uma referência.
--
--  FORMATO, uma linha por tópico:
--      Rótulo: termo / outro termo / mais um
--  O que vem antes dos dois pontos é o nome do tópico; depois vêm as
--  formas aceites de o dizer. Basta UMA delas aparecer na resposta para
--  o tópico contar.
--
--  PORQUE NÃO SE USOU O CAMPO "AJUDA" QUE JÁ EXISTIA: a ajuda viaja
--  para a página do formando (o `teste_abrir` só corta a chave). O
--  mínimo esperado é do formador, e nunca pode ir no mesmo saco.
--
--  E porque é que o `teste_aplicar` e o `teste_abrir` ficam intactos:
--  o esperado NÃO entra na cópia congelada da aplicação. Quem corrige
--  vai buscá-lo ao teste, pela função nova aqui em baixo. Assim não há
--  caminho nenhum por onde ele possa chegar ao formando - nem hoje nem
--  numa distração de amanhã.
--
--  COMO USAR: Supabase -> SQL Editor -> colar -> Run. Idempotente.
-- =====================================================================

alter table public.teste_itens add column if not exists esperado text not null default '';

-- ---------------------------------------------------------------------
-- Ler o teste: passa a trazer o esperado (só o formador chama isto)
-- ---------------------------------------------------------------------
create or replace function public.teste_ler(p_token uuid, p_id uuid)
returns json language plpgsql security definer set search_path = public as $$
declare t public.testes; v_itens json;
begin
  perform _repo_root(p_token);
  select * into t from testes where id = p_id;
  if t.id is null then raise exception 'NAO_ENCONTRADO'; end if;
  select coalesce(json_agg(json_build_object(
           'id', i.id, 'tipo', i.tipo, 'enunciado', i.enunciado, 'ajuda', i.ajuda,
           'opcoes', i.opcoes, 'certa', i.certa, 'pontos', i.pontos,
           'esperado', i.esperado) order by i.ordem), '[]'::json)
    into v_itens from teste_itens i where i.teste_id = t.id;
  return json_build_object('id', t.id, 'titulo', t.titulo, 'descricao', t.descricao,
    'modulo', t.modulo, 'espaco_id', t.espaco_id, 'chave_ok', t.chave_ok, 'itens', v_itens);
end $$;

-- ---------------------------------------------------------------------
-- Gravar: igual ao que já era, mais o esperado
-- ---------------------------------------------------------------------
create or replace function public.teste_gravar(p_token uuid, p_id uuid, p_dados jsonb)
returns json language plpgsql security definer set search_path = public as $$
declare v_id uuid := p_id; it jsonb; n int := 0; v_ids uuid[] := '{}'; v_it uuid;
begin
  perform _repo_root(p_token);
  if coalesce(trim(p_dados->>'titulo'),'') = '' then raise exception 'SEM_TITULO'; end if;

  if v_id is null then
    insert into testes(espaco_id, titulo, descricao, modulo, chave_ok)
      values (nullif(p_dados->>'espaco_id','')::uuid, trim(p_dados->>'titulo'),
              coalesce(p_dados->>'descricao',''), coalesce(p_dados->>'modulo',''),
              coalesce((p_dados->>'chave_ok')::boolean, false))
      returning id into v_id;
  else
    update testes set titulo = trim(p_dados->>'titulo'),
           descricao = coalesce(p_dados->>'descricao',''),
           modulo    = coalesce(p_dados->>'modulo',''),
           espaco_id = nullif(p_dados->>'espaco_id','')::uuid,
           chave_ok  = coalesce((p_dados->>'chave_ok')::boolean, chave_ok),
           atualizado_em = now()
     where id = v_id;
    if not found then raise exception 'NAO_ENCONTRADO'; end if;
  end if;

  for it in select * from jsonb_array_elements(coalesce(p_dados->'itens','[]'::jsonb)) loop
    v_it := nullif(it->>'id','')::uuid;
    if v_it is not null and exists (select 1 from teste_itens where id = v_it and teste_id = v_id) then
      update teste_itens set ordem = n, tipo = coalesce(it->>'tipo','escolha'),
             enunciado = coalesce(it->>'enunciado',''), ajuda = coalesce(it->>'ajuda',''),
             opcoes = coalesce(it->'opcoes','[]'::jsonb),
             certa = case when jsonb_typeof(coalesce(it->'certa','null'::jsonb)) = 'null'
                          then null else it->'certa' end,
             pontos = coalesce((it->>'pontos')::numeric, 1),
             esperado = coalesce(it->>'esperado','')
       where id = v_it;
    else
      insert into teste_itens(teste_id, ordem, tipo, enunciado, ajuda, opcoes, certa, pontos, esperado)
        values (v_id, n, coalesce(it->>'tipo','escolha'), coalesce(it->>'enunciado',''),
                coalesce(it->>'ajuda',''), coalesce(it->'opcoes','[]'::jsonb),
                case when jsonb_typeof(coalesce(it->'certa','null'::jsonb)) = 'null'
                     then null else it->'certa' end,
                coalesce((it->>'pontos')::numeric, 1),
                coalesce(it->>'esperado',''))
        returning id into v_it;
    end if;
    v_ids := v_ids || v_it;
    n := n + 1;
  end loop;

  delete from teste_itens where teste_id = v_id and not (id = any(v_ids));
  update testes set atualizado_em = now() where id = v_id;
  return json_build_object('ok', true, 'id', v_id);
end $$;

-- ---------------------------------------------------------------------
-- O critério, para quem está a corrigir uma aplicação
-- ---------------------------------------------------------------------
--   Devolve { id_da_pergunta: "o mínimo esperado" }. Vai buscá-lo ao
--   teste e não à cópia congelada: as perguntas guardam o seu id quando
--   o teste é editado, por isso casa na mesma - e um critério afinado
--   hoje serve logo para corrigir uma aplicação de ontem.
create or replace function public.teste_esperados(p_token uuid, p_aplicacao_id uuid)
returns json language plpgsql security definer set search_path = public as $$
declare a public.teste_aplicacoes; v json;
begin
  perform _repo_root(p_token);
  select * into a from teste_aplicacoes where id = p_aplicacao_id;
  if a.id is null then raise exception 'NAO_ENCONTRADO'; end if;
  select coalesce(json_object_agg(i.id::text, i.esperado), '{}'::json) into v
    from teste_itens i
   where i.teste_id = a.teste_id and coalesce(i.esperado,'') <> '';
  return v;
end $$;

revoke all on function public.teste_esperados(uuid, uuid) from public, anon;
grant execute on function public.teste_esperados(uuid, uuid) to anon, authenticated;

notify pgrst, 'reload schema';

-- ---------------------------------------------------------------------
-- Conferir
-- ---------------------------------------------------------------------
--   select enunciado, esperado from teste_itens where tipo = 'aberta';
--   -- e que o formando continua sem ver nada disto:
--   select public.teste_abrir('00000000-0000-0000-0000-000000000000');
