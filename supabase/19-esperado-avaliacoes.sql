-- =====================================================================
--  CRM - O MÍNIMO ESPERADO DAS AVALIAÇÕES FINAIS 10868 E 10870
-- =====================================================================
--  Vem das respostas-modelo dos formulários de 2025 ("Avaliação com
--  Respostas"). Não é a resposta-modelo copiada: é o mínimo, partido em
--  tópicos, que é o que se consegue conferir numa leitura - e o que
--  permite à app sugerir uma pontuação.
--
--  Uma linha = um tópico. Antes dos dois pontos, o nome; depois, as
--  formas aceites de o dizer, separadas por "/". Basta uma delas
--  aparecer para o tópico contar. Afina-os à vontade em Testes: quanto
--  melhor estiverem, melhor é a sugestão.
--
--  Corre 18-teste-esperado.sql primeiro. Idempotente: escreve por cima.
--  COMO USAR: Supabase -> SQL Editor -> colar -> Run.
-- =====================================================================

do $$
declare v uuid;
begin
  -- =================== 10868 - CRM Analytics ========================
  select id into v from public.testes where titulo = 'Avaliação final - 10868';
  if v is not null then
    update public.teste_itens set esperado =
      E'Componentes: processos / tecnologia / pessoas / gestão de contactos / vendas / marketing / atendimento / visão 360\n'
      'Vantagens: relacionamento / histórico centralizado / eficiência / receita / venda cruzada / previsões / decisões com dados / indicadores / hiperpersonalização\n'
      'Desafios: cultura / registar as interações / qualidade dos dados / RGPD / segurança / integração / ERP / custos / formação'
     where teste_id = v and tipo = 'aberta' and ordem = 12;

    update public.teste_itens set esperado =
      E'O que é: adaptar / personalizar a cada cliente / evolução da personalização / experiência individual\n'
      'Como se faz: dados / análise / tecnologia / perfis / personas / segmentação / comportamento\n'
      'Porque importa: clientes exigentes / infiéis / expectativas / diferenciação / fidelização / relevância'
     where teste_id = v and tipo = 'aberta' and ordem = 13;

    update public.teste_itens set esperado =
      E'Marketing relacional: estratégia / relações duradouras / confiança / fidelização / longo prazo\n'
      'CRM: ferramenta / sistema / tecnologia / organiza a informação / põe a estratégia em prática\n'
      'Juntos: fortalecem a relação / aumentam a fidelidade / mais vendas / crescimento / satisfação'
     where teste_id = v and tipo = 'aberta' and ordem = 14;

    update public.teste_itens set esperado =
      E'Decisões informadas: factos / informação válida / rigor / precisão / consistência / menos intuição\n'
      'O que permite: identificar tendências / padrões / ajustar investimentos / medir / prever\n'
      'Resultado: melhores resultados / reduzir riscos / reduzir erros / menos desperdício'
     where teste_id = v and tipo = 'aberta' and ordem = 15;

    update public.teste_itens set esperado =
      E'O que é: cliente pontual passa a cliente fiel / repete a compra / relação de confiança duradoura\n'
      'Porque é o objetivo: reduz a rotatividade / churn / custa menos do que angariar / reduz custos\n'
      'Consequência: mais receita / crescimento / menos reclamações / permanência do negócio'
     where teste_id = v and tipo = 'aberta' and ordem = 16;
  end if;

  -- =================== 10870 - Administração de CRM =================
  select id into v from public.testes where titulo = 'Avaliação final - 10870';
  if v is not null then
    update public.teste_itens set esperado =
      E'Recolher só o essencial: mínimo necessário / apenas os dados essenciais / não pedir o que não é preciso / a idade pode não ser necessária\n'
      'Finalidade: definir a finalidade / limitação da finalidade / não usar para outros fins\n'
      'Medidas: menos dados recolhidos e guardados / rever o formulário / campos facultativos / prazo de conservação'
     where teste_id = v and tipo = 'aberta' and ordem = 12;

    update public.teste_itens set esperado =
      E'Sim: deve ser assegurada / deve ser garantida / o titular tem esse direito\n'
      'Condições: tratamento automatizado / consentimento / execução de contrato / dados fornecidos pelo titular\n'
      'Como: formato estruturado / de uso corrente / leitura automática / transmitir a outro responsável'
     where teste_id = v and tipo = 'aberta' and ordem = 13;

    update public.teste_itens set esperado =
      E'Tratamento justo: transparente / justo / não discriminatório / decisões automatizadas / enviesamento\n'
      'Avaliação de impacto: AIPD / avaliação de impacto / identificar e mitigar riscos / direitos e liberdades\n'
      'Medidas: técnicas e organizativas / segurança / privacidade / proporcional / intervenção humana / explicar a decisão'
     where teste_id = v and tipo = 'aberta' and ordem = 14;

    update public.teste_itens set esperado =
      E'Acesso: limitar o acesso a pessoas autorizadas / palavras-passe / senhas / perfis de acesso\n'
      'Proteger e guardar: fechaduras / antivírus / cópias de segurança / backups / local seguro / cifrar\n'
      'Minimização e pessoas: só os dados necessários / finalidade / formar os colaboradores / boas práticas'
     where teste_id = v and tipo = 'aberta' and ordem = 15;

    update public.teste_itens set esperado =
      E'Só o necessário e protegido: dados necessários / minimização / acessos não autorizados / segurança / prazo de conservação\n'
      'Direito de acesso: cópia / formato acessível / prazos legais / responder ao titular / identificar quem pede\n'
      'Cuidados: privacidade de terceiros / registo dos pedidos e das respostas / medidas técnicas e organizativas'
     where teste_id = v and tipo = 'aberta' and ordem = 16;
  end if;
end $$;

-- ---------------------------------------------------------------------
-- Conferir
-- ---------------------------------------------------------------------
--   select t.titulo, i.ordem, left(i.esperado, 60)
--     from teste_itens i join testes t on t.id = i.teste_id
--    where i.tipo = 'aberta' order by t.titulo, i.ordem;
