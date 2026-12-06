-- =====================================================================
--  CRM - AFINAR O MÍNIMO ESPERADO A PARTIR DA CORREÇÃO
-- =====================================================================
--  Duas coisas:
--
--  1) teste_esperado_gravar - grava o mínimo esperado de UMA pergunta,
--     a partir da janela de correção. Escreve no teste (não na cópia
--     congelada da aplicação), por isso vale logo para todas as entregas
--     e para as próximas vezes que o teste for aplicado. O formando
--     continua sem o ver: o teste_aplicar copia campo a campo e não o leva.
--
--  2) As formas aceites das avaliações finais 10868 e 10870, alargadas
--     com o que os alunos escrevem de facto (ex.: "mais rentável",
--     "procurar novos clientes"). Substituem as do SQL 19.
--
--  Corre depois do 18 e do 19. Idempotente.
--  COMO USAR: Supabase -> SQL Editor -> colar -> Run.
-- =====================================================================

create or replace function public.teste_esperado_gravar(
  p_token uuid, p_aplicacao_id uuid, p_item_id uuid, p_esperado text)
returns json language plpgsql security definer set search_path = public as $$
declare a public.teste_aplicacoes; n int;
begin
  perform _repo_root(p_token);
  select * into a from teste_aplicacoes where id = p_aplicacao_id;
  if a.id is null then raise exception 'NAO_ENCONTRADO'; end if;
  update teste_itens set esperado = coalesce(p_esperado, '')
   where id = p_item_id and teste_id = a.teste_id and tipo = 'aberta';
  get diagnostics n = row_count;
  if n = 0 then raise exception 'NAO_ENCONTRADO'; end if;
  update testes set atualizado_em = now() where id = a.teste_id;
  return json_build_object('ok', true);
end $$;

revoke all on function public.teste_esperado_gravar(uuid, uuid, uuid, text) from public, anon;
grant execute on function public.teste_esperado_gravar(uuid, uuid, uuid, text) to anon, authenticated;

do $$
declare v uuid;
begin
  -- =================== 10868 - CRM Analytics ========================
  select id into v from public.testes where titulo = 'Avaliação final - 10868';
  if v is not null then
    update public.teste_itens set esperado =
'Componentes: processos / tecnologia / pessoas / gestão de contactos / gestão de clientes / leads / vendas / marketing / atendimento / serviço ao cliente / análise de dados / automação / visão 360
Vantagens: histórico centralizado / centralizar a informação / organizar a informação / eficiência / produtividade / automatizar tarefas / tempo de resposta / receita / aumentar vendas / venda cruzada / previsões / melhores decisões / indicadores / personalização / satisfação / fidelização / relação com os clientes
Desafios: resistência à mudança / mudança cultural / cultura / adaptar a equipa / custos / formação / treino / treinar / qualidade dos dados / dados redundantes / integração / sistemas existentes / compatível / ERP / RGPD / segurança / registar as interações'
     where teste_id = v and tipo = 'aberta' and ordem = 12;

    update public.teste_itens set esperado =
'O que é: adaptar / ajustar / à medida / individualizada / única / cada interação / evolução da segmentação
Como se faz: dados / inteligência artificial / tempo real / perfis / personas / segmentação / comportamento / preferências / histórico
Porque importa: clientes exigentes / menos fiéis / lealdade / expectativas / diferenciação / fidelização / fidelizar / satisfação / confiança / melhora a experiência / relevantes / mais vendas / valorizado'
     where teste_id = v and tipo = 'aberta' and ordem = 13;

    update public.teste_itens set esperado =
'Marketing relacional: estratégia / duradouro / longo prazo / longo termo / próximas / fortes / confiança / manter os clientes
CRM: ferramenta / sistema / plataforma / tecnologia / software / organiza a informação / gere a informação / armazena / guarda / dados dos clientes / pilar / suporte / executar / põe em prática
Juntos: complementam / lado a lado / ligados / apoia / fortalecem / fidelização / fidelizar / satisfação / mais vendas / crescimento / personalizar'
     where teste_id = v and tipo = 'aberta' and ordem = 14;

    update public.teste_itens set esperado =
'Decisões informadas: factos / informações reais / dados concretos / rigor / precisão / objetivas / informadas / seguras / estratégicas / intuição / palpites / instinto / feeling / empírico
O que permite: identificar tendências / padrões / oportunidades / conhecer melhor os clientes / compreender os clientes / necessidades / comportamento / gostos / preferências / perceber o que funciona / ajustar investimentos / medir / prever
Resultado: melhores resultados / vender melhor / erros / riscos / desperdício / retorno / rentáveis / eficácia / eficazes / competitividade / sucesso / atrair clientes / inovar / inovação'
     where teste_id = v and tipo = 'aberta' and ordem = 15;

    update public.teste_itens set esperado =
'O que é: cliente fiel / leal / voltar a comprar / repete a compra / relação duradoura / relação contínua / manter o cliente / reter / retenção / clientes fixos
Porque é o objetivo: custa menos do que angariar / mais barato / rentável / rentabilidade / mais fácil de manter / procurar novos / conquistar novos / adquirir / angariar / rotatividade / churn / reduzir custos
Consequência: receita / faturação / faturamento / crescimento / recomendam / recomendação / passa a palavra / gastam mais / menos reclamações / estabilidade / estável / negócio duradouro / feedback / reviews'
     where teste_id = v and tipo = 'aberta' and ordem = 16;
  end if;

  -- =================== 10870 - Administração de CRM =================
  select id into v from public.testes where titulo = 'Avaliação final - 10870';
  if v is not null then
    update public.teste_itens set esperado =
'Só o essencial: mínimo necessário / só o necessário / apenas o essencial / estritamente necessários / indispensáveis / adequados e pertinentes / não pedir o que não é preciso / excessivos / dispensáveis
Finalidade: finalidade / propósito / objetivo específico / limitação da finalidade / utilizar só para
Medidas: campos facultativos / campos opcionais / campos obrigatórios / rever os campos / retirar / prazo de conservação / apagar / eliminar / anonimizar / pseudonimizar / consentimento / política de privacidade / informar o titular / transparência'
     where teste_id = v and tipo = 'aberta' and ordem = 12;

    update public.teste_itens set esperado =
'Direito do titular: direito / titular / artigo 20 / obrigação legal / pedir os seus dados
Condições: tratamento automatizado / automatizado / consentimento / execução de contrato / contrato / fornecidos pelo titular / fornecidos pelo próprio
Como: formato estruturado / estruturado / uso corrente / leitura automática / legível por máquina / transmitir a outro responsável / outro ginásio / outro profissional / transferir / exportar / ficheiro / Excel'
     where teste_id = v and tipo = 'aberta' and ordem = 13;

    update public.teste_itens set esperado =
'Sem enviesamento: enviesamento / enviesado / preconceito / igualdade / critérios objetivos / dados representativos / testar / auditar / auditoria / monitorizar / rever os resultados
Avaliação de impacto: AIPD / avaliação de impacto / impacto / mitigar riscos / riscos / direitos e liberdades / encarregado de proteção de dados
Transparência e pessoas: transparência / explicar / informar o cliente / intervenção humana / revisão humana / contestar / direito de oposição / minimização / segurança / medidas técnicas e organizativas'
     where teste_id = v and tipo = 'aberta' and ordem = 14;

    update public.teste_itens set esperado =
'Acesso: limitar o acesso / pessoas autorizadas / palavras-passe / passwords / senhas / perfis de acesso / acesso restrito
Guardar em segurança: fechaduras / armário fechado / antivírus / cópias de segurança / backups / local seguro / cifrar / encriptar / atualizações
Minimização, consentimento e pessoas: só os dados necessários / necessários / finalidade / consentimento / autorização / cancelar a subscrição / formar os colaboradores / formação / boas práticas'
     where teste_id = v and tipo = 'aberta' and ordem = 15;

    update public.teste_itens set esperado =
'Só o necessário e protegido: dados necessários / minimização / acessos não autorizados / acesso restrito / segurança / prazo de conservação / apagar / cifrar
Direito de acesso: identificar quem pede / confirmar a identidade / verificar a identidade / cópia / formato acessível / prazos legais / responder ao titular / gratuito
Cuidados: terceiros / outras pessoas na chamada / registo dos pedidos / registar o pedido / medidas técnicas e organizativas / confidencialidade / só ao próprio titular / não divulgar'
     where teste_id = v and tipo = 'aberta' and ordem = 16;
  end if;
end $$;

notify pgrst, 'reload schema';

-- ---------------------------------------------------------------------
-- Conferir (devem vir 10 linhas, todas com texto)
-- ---------------------------------------------------------------------
--   select t.titulo, i.ordem, left(i.esperado, 60)
--     from teste_itens i join testes t on t.id = i.teste_id
--    where i.tipo = 'aberta' order by t.titulo, i.ordem;
