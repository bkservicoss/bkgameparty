-- BK Game Party · 005: nomes dos jogos pela função (os nomes do Chá da Ana Helena eram exclusivos daquela festa).
-- Os anfitriões de cada festa podem renomear na Área dos Papais (equipe.gp_admin_brincadeira_nome).
update public.gp_mod_brincadeiras set nome = v.nome, descricao = v.descricao
from (values
  ('bet', 'Palpite do Nascimento', 'Gire a máquina e dê seu palpite de altura e peso {do_bebe} ao nascer. Acertou os dois? Ganha um brinde!'),
  ('mensagem-carinho', 'Mural de Recados', 'Deixe um recadinho com amor para {o_bebe} e para os papais.'),
  ('palavra-secreta', 'Palavra Secreta', 'Receba uma palavra secreta. Os papais sorteiam: quem tiver a última palavra que não saiu, ganha!'),
  ('show-bebezao', 'Verdadeiro ou Falso', 'Perguntas de verdadeiro ou falso ao vivo, todos contra todos. Quem acertar mais leva!'),
  ('jogo-mimica', 'Mímica', 'Duplas, roleta de temas e 60 segundos para adivinhar o máximo de palavras!'),
  ('batata-quente', 'Batata-Quente', 'A batata chega com uma prenda! Não cumpriu ou ela estourou na sua mão? Está fora. Fica quem sobrar.')
) v(id, nome, descricao)
where gp_mod_brincadeiras.tipo = 'cha-de-bebe' and gp_mod_brincadeiras.id = v.id;

-- festas já criadas que ainda usam os nomes antigos do modelo
update public.gp_brincadeiras b set nome = m.nome, descricao = gp__txt(b.festa_id, m.descricao)
from public.gp_mod_brincadeiras m join public.gp_festas f on f.tipo = m.tipo
where b.festa_id = f.id and b.id = m.id
  and (b.nome in ('Show do Bebezão', 'Jogo da Mímica', 'Mensagem de Carinho') or b.nome like 'BET d_ %');
