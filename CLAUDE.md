# CLAUDE.md: BK Game Party (bkgameparty)

App de celular com brincadeiras para festas: cada festa tem o seu link, os convidados se cadastram e jogam ao vivo, e os anfitriões conduzem tudo pela Área dos Papais. O primeiro tipo de festa é o **Chá de Bebê**, com as brincadeiras copiadas do app do Chá da Ana Helena (`bkservicoss/anahelenaabordo`).
Projeto privado da BK Serviços & Sistemas.

## Como o dono trabalha
- **Não instala nada no computador.** Tudo na nuvem: GitHub Pages para hospedar, Supabase para o banco, GitHub Actions para a rotina da prévia.
- Fala português do Brasil. Interface, README, commits e comentários em português.
- Prefere passo a passo curto, com o caminho exato dos menus.
- Quando houver decisões a tomar, perguntar em checklist com opções para marcar.

## Mapa
- `index.html`: o app inteiro (HTML, CSS e JavaScript). Telas: entrada = **página de apresentação do produto** no estilo de seções do festafacil.net (só a estrutura; classes `lp-*`, largura total com `body.vitrine`): herói, código da festa, jornada em 4 passos com celulares de demonstração, anfitriões, "Algumas das nossas dinâmicas" (cartões `.lp-flip` com a tela do jogo em `img/jogos/*.webp` na frente e as regras no verso; viram com o mouse e, no celular, com um toque), diferenciais, "Para todo tipo de festa" (sem selos de "pronto"/"em breve": os jogos servem para qualquer evento e a equipe adapta o conteúdo; cartões com imagem `img/tipos/*.webp`, ilustrações provisórias trocáveis no Designer), perguntas e WhatsApp para orçamento; nunca mostrar preços, cadastro, BET do bebê, lista de brincadeiras, Mensagem de Carinho, Show do Bebezão, Mímica, Batata-Quente, Palavra Secreta, Área dos Papais (`#papais`) e o painel da equipe (`#equipe`).
- `supabase/001_tabelas.sql` (tabelas `gp_*`), `002_modelos.sql` (conteúdo do modelo Chá de Bebê), `003_funcoes.sql` (funções), `004_divulgacao.sql` (linha da prévia na Área da Equipe), `005_nomes_genericos.sql` (nomes pela função), `006_fotos_pagina.sql` (fotos da página: tabela `gp_pagina_fotos`, funções `equipe.gp_pagina_fotos`/`equipe.gp_equipe_foto` e envio na pasta `gameparty/` do bucket `equipe-site`). Já aplicados no projeto Supabase; servem de registro e para recriar.
- `previa.png` (1200 × 630) e `icone.png` (512 × 512), na identidade do BK Game Party; `marca/` com o logo e o símbolo.
- `.github/workflows/divulgacao.yml` + `.github/divulgacao.py`: rotina **Prévia do WhatsApp** (cópia igual de `ferramentas/divulgacao.py` do `bkservicoss.github.io`).

## Como rodar / publicar
- GitHub Pages: **Settings → Pages → Source: Deploy from a branch → `main` / `(root)`**. Endereço: `https://bkservicoss.com.br/bkgameparty/` (o domínio vem do site da BK).
- Link de uma festa: `https://bkservicoss.com.br/bkgameparty/?f=CODIGO`. Anfitriões: o mesmo link com `#papais`. Equipe BK: `#equipe`.
- A rotina da prévia roda a cada 30 min (e pelo botão *Run workflow*) e só faz commit em `index.html` quando algo mudou.

## Arquitetura e regras que não podem quebrar
- Supabase: projeto **BK Serviços & Sistemas** (`nmrxdymgxqlgrgeizgso`). Tabelas `gp_*` no `public`, RLS ligada e **sem acesso direto**. Funções chamáveis `gp_*` no esquema **`equipe`** (o único exposto pela API), `security definer`, `search_path = public`; internas `gp__*` no `public`, sem permissão para `anon`/`authenticated`. O app manda `Content-Profile: equipe`. Função nova: criar em `equipe`, dar `grant execute` e rodar `notify pgrst, 'reload schema'`.
- **Toda tabela de jogo leva `festa_id`**; nada de linha única (`id = 1`). O convidado é identificado pelo `id` dele e a festa vem do cadastro (`gp__festa_de`).
- **Acessos:** a equipe BK cria as festas e libera login e senha de cada anfitrião (quantos precisar) no painel `#equipe`, que usa a sessão da Área da Equipe (`localStorage` `bk-equipe-sessao`, mesmo endereço) e exige `equipe.pode('modulos','bk')` e 2FA confirmado (aal2) para quem tem autenticador. Anfitrião não cria outros anfitriões.
- **Designer** (`#equipe` → aba Designer): toda `<img>` da página com `data-foto="<chave>"` vira foto trocável pela equipe, sem mexer no código. Imagem nova na página que o dono possa querer trocar deve levar `data-foto` (chave em minúsculas com hífen) e um `alt` claro, que vira o nome no Designer.
- Anfitrião entra com código da festa + login + senha (bcrypt) e recebe um **token de sessão de 30 dias**; o banco guarda só o hash (sha256) em `gp_sessoes`. Senha nova ou acesso desligado derrubam as sessões. 5 erros bloqueiam o login da festa por 5 minutos.
- Na interface do Chá de Bebê é sempre **"Área dos Papais"**, nunca "admin".
- **Nomes dos jogos pela função** (Palpite do Nascimento, Mural de Recados, Palavra Secreta, Verdadeiro ou Falso, Mímica, Batata-Quente); os anfitriões renomeiam por festa (`gp_brincadeiras.nome`/`descricao`, `equipe.gp_admin_brincadeira_nome`). No app, nomes de jogo entram como marcador `{n:<id>}` (ids internos continuam: `bet`, `mensagem-carinho`, `palavra-secreta`, `show-bebezao`, `jogo-mimica`, `batata-quente`); padrões em `NOMES_PADRAO`. Nunca escrever nome de jogo fixo no texto.
- Textos com o nome do bebê usam marcadores trocados pelo app: `{festa}`, `{bebe}`, `{o_bebe}` (a Ana), `{O_bebe}` (A Ana), `{do_bebe}` (da Ana). No banco, `gp__txt` faz o mesmo quando a festa é criada.
- Medidas em inteiros: altura em **mm**, peso em **g**. Ganha só quem acerta os dois exatos.
- Modelos (`gp_mod_*`) são copiados para a festa na criação (`gp__semear`): mudar um modelo não mexe em festas já criadas.
- Migrações com `delete` dentro de funções pedem confirmação no conector do Supabase; quem estiver aplicando precisa aprovar na hora (senão o pedido expira). Para lógica nova, prefira marcar registros como inativos.

## Nova brincadeira
1. Linha em `gp_mod_brincadeiras` (e em `gp_brincadeiras` das festas que já existem), com `sempre = false`.
2. Tela no `index.html` e clique em `#lista` (`data-b`).
3. Tabelas `gp_<sigla>_*` com `festa_id` e funções `equipe.gp_*`, sem acesso direto.
4. Atualizar o README.

## Novo tipo de festa
- Liberar o tipo no `check` de `gp_festas.tipo`, criar o conteúdo em `gp_mod_*` e o tema visual/vocabulário no `index.html` (hoje o Chá de Bebê usa o tema rosa da Ursinha e "Área dos Papais").

## Segurança
- Nunca versionar tokens, chaves ou `.env`. A chave `anon` no `index.html` é pública por natureza; o acesso real é decidido pelas funções.
- Se o dono colar um token ou senha no chat: não usar, não repetir, orientar a gerar outro e salvar direto no lugar seguro (GitHub Secrets ou Vault do Supabase).

## Identidade visual
- **Identidade BK Game Party** (tela de entrada, painel da equipe, ícone e prévia): explosão de confete colorida, três balões e a galera de braços erguidos em volta do letreiro "BK / GAME / PARTY". Arquivos em `marca/` (`logo.svg`, `logo.png` 1200 px com fundo transparente, `simbolo.svg` sem texto, `gerar.py` que desenha os dois SVG). No `index.html` viram os símbolos `#gpLogo` e `#gp`.
- Cores: Coral `#EF4B2C` (botões e destaques), Roxo `#5B2E83` (títulos e texto forte), Amarelo `#F6C23A`, Azul `#5DB7E5`, Verde `#9CC23A`, Laranja BK `#E47800`, fundo Creme `#FFF8EE`. Títulos em Montserrat ExtraBold Itálico (a fonte da marca BK); texto em Fredoka no app.
- O desenho é original: inspirado nas referências do dono (confete, balões, gente comemorando), sem copiar nenhuma.
- Festa de Chá de Bebê: tema rosa da Ursinha (Fredoka e Dancing Script), igual ao app do Chá da Ana Helena.
- **Barra superior na página do produto e no painel da equipe:** fundo claro (creme), símbolo e o nome **BK GAME PARTY** em Montserrat ExtraBold Itálico nas mesmas cores do logo (BK e PARTY em roxo `#5B2E83`, GAME em coral `#EF4B2C`), com "Brincadeiras de festa" embaixo. O dono não quer a barra escura (contraste forte demais). Dentro de uma festa a barra mostra o nome e a data da festa no tema dela.
- **Barra superior com o link "BK Serviços ↗"** para `https://bkservicoss.com.br/` em nova aba (`target="_blank" rel="noopener"`), sempre visível, no computador e no celular.
- **Link de divulgação (prévia do WhatsApp):** metatags `og:`/`twitter:` escritas no `index.html`, com imagem 1200 × 630 de endereço completo. Editáveis só na Área da Equipe em *Comunicação → Link de divulgação* (site `gameparty`, editado pela Comunicação da BK; tabela `equipe.divulgacao`). A rotina grava as mudanças no `index.html`.

## README
- Seguir o padrão dos repositórios da BK: logo centralizada, frase de apresentação, selos, Sumário, tabelas, estrutura do repositório, pendências e rodapé `Projeto privado · BK Serviços & Sistemas`. Toda mudança no repositório entra no README no mesmo trabalho.

## Repositórios novos
- Sempre que o dono criar um repositório novo, perguntar se ele quer criar o `CLAUDE.md` e se os sites do projeto entram no BK Serviços HUB. (O BK Game Party **não** entra no HUB: decisão do dono.)
