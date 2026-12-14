-- BK Game Party · 002: conteúdo do modelo "cha-de-bebe".
-- Palavras (Palavra Secreta e Mímica) e prendas vêm do app do Chá da Ana Helena (tabelas cha_*).
-- Marcadores trocados na criação da festa: {bebe} = nome; {o_bebe} = "a Ana" / "o Pedro"; {do_bebe} = "da Ana" / "do Pedro".

insert into public.gp_mod_brincadeiras(tipo, id, nome, descricao, sempre, ordem) values
  ('cha-de-bebe','bet','BET {do_bebe}','Adivinhe a altura e o peso {do_bebe} ao nascer. Acertou os dois? Ganha um brinde!', true, 1),
  ('cha-de-bebe','mensagem-carinho','Mensagem de Carinho','Deixe um recadinho com amor para {o_bebe} e para os papais.', true, 2),
  ('cha-de-bebe','palavra-secreta','Palavra Secreta','Receba uma palavra secreta. Os papais sorteiam: quem tiver a última palavra que não saiu, ganha!', false, 3),
  ('cha-de-bebe','show-bebezao','Show do Bebezão','Perguntas de Verdadeiro ou Falso ao vivo, todos contra todos. Quem acertar mais leva!', false, 4),
  ('cha-de-bebe','jogo-mimica','Jogo da Mímica','Duplas, roleta de temas e 60 segundos para adivinhar o máximo de palavras!', false, 5),
  ('cha-de-bebe','batata-quente','Batata-Quente','A batata chega com uma prenda! Não cumpriu ou ela estourou na sua mão? Está fora. Fica quem sobrar.', false, 6)
on conflict do nothing;

insert into public.gp_mod_ps_palavras(tipo, palavra, ordem) select 'cha-de-bebe', palavra, ordem from public.cha_ps_palavras on conflict do nothing;
insert into public.gp_mod_mm_palavras(tipo, tema, palavra) select 'cha-de-bebe', tema, palavra from public.cha_mm_palavras on conflict do nothing;
insert into public.gp_mod_bq_prendas(tipo, tema, texto) select 'cha-de-bebe', tema, texto from public.cha_bq_prendas on conflict do nothing;

-- Show do Bebezão: 1 a 12 são modelos sobre a família (os anfitriões trocam pelo que é verdade na festa deles);
-- 13 a 20 são curiosidades sobre bebês, iguais às do Chá da Ana Helena.
insert into public.gp_mod_sb_perguntas(tipo, ordem, texto, correta, explicacao) values
  ('cha-de-bebe', 1, 'A mamãe descobriu a gravidez com um teste de farmácia.', 'V', ''),
  ('cha-de-bebe', 2, 'O nome {bebe} foi escolha do papai.', 'F', ''),
  ('cha-de-bebe', 3, 'Os papais já tinham escolhido o nome antes da gravidez.', 'F', ''),
  ('cha-de-bebe', 4, 'A mamãe teve desejos de comida estranhos durante a gravidez.', 'V', ''),
  ('cha-de-bebe', 5, 'O papai se emocionou ao ouvir o coração do bebê pela primeira vez.', 'V', ''),
  ('cha-de-bebe', 6, 'A mamãe enjoou muito nos primeiros meses.', 'V', ''),
  ('cha-de-bebe', 7, '{bebe} chuta mais à noite do que de dia.', 'V', ''),
  ('cha-de-bebe', 8, 'O papai já sabe trocar fralda.', 'V', ''),
  ('cha-de-bebe', 9, 'O quartinho já está pronto.', 'F', ''),
  ('cha-de-bebe', 10, 'A primeira roupinha foi comprada pela mamãe.', 'V', ''),
  ('cha-de-bebe', 11, 'O papai montou o berço sozinho.', 'F', ''),
  ('cha-de-bebe', 12, 'Os papais já arrumaram a mala da maternidade.', 'V', '')
on conflict do nothing;
insert into public.gp_mod_sb_perguntas(tipo, ordem, texto, correta, explicacao)
  select 'cha-de-bebe', ordem, texto, correta, explicacao from public.cha_sb_perguntas where ordem between 13 and 20
on conflict do nothing;
