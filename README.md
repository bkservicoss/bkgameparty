<p align="center"><img src="icone.png" alt="BK Game Party" width="140"></p>

<h1 align="center">BK Game Party</h1>

<p align="center"><b>Brincadeiras de festa direto no celular de cada convidado: cadastro rápido, jogos ao vivo e um painel para os anfitriões conduzirem tudo.</b><br>
Página única (HTML, CSS e JavaScript) publicada no GitHub Pages, com banco no Supabase.</p>

<p align="center">
<img src="https://img.shields.io/badge/status-em%20prepara%C3%A7%C3%A3o-E47800" alt="status">
<img src="https://img.shields.io/badge/plataforma-web%20%2F%20celular-1A1A1A" alt="plataforma">
<img src="https://img.shields.io/badge/banco-Supabase-A85400" alt="banco">
<img src="https://img.shields.io/badge/uso-privado-F0A83C" alt="uso privado">
</p>

---

## Sumário

1. [Visão geral](#1-visão-geral)
2. [Como funciona uma festa](#2-como-funciona-uma-festa)
3. [Brincadeiras do Chá de Bebê](#3-brincadeiras-do-chá-de-bebê)
4. [Área dos Papais](#4-área-dos-papais)
5. [Painel da equipe BK](#5-painel-da-equipe-bk)
6. [Estado do projeto](#6-estado-do-projeto)
7. [Identidade visual](#7-identidade-visual)
8. [Configuração](#8-configuração)
9. [Banco de dados](#9-banco-de-dados)
10. [Estrutura do repositório](#10-estrutura-do-repositório)
11. [Segurança](#11-segurança)
12. [Pendências](#12-pendências)

---

## 1. Visão geral

| Item | Detalhe |
|---|---|
| Endereço | https://bkservicoss.com.br/bkgameparty/ |
| Página de apresentação | O endereço sem código de festa mostra a página do produto, em layout de seções que alternam roxo-escuro e claro (inspirado na estrutura do festafacil.net, com textos e marca próprios): herói com celular de demonstração, "Já tem um convite?" (código da festa), jornada em 4 passos com celulares mostrando o app, painel dos anfitriões, "Algumas das nossas dinâmicas" (cartões com a tela real de cada jogo, em `img/jogos/`, cada uma numa festa de exemplo diferente (chá revelação, chá de bebê, aniversário, casamento, confraternização e 15 anos), que viram ao passar o mouse, ou ao tocar no celular, e mostram as regras; mais jogos virão), "Para todo tipo de festa" (os jogos são a base e a equipe adapta perguntas, palavras e prendas ao tema; oito cartões com imagem: aniversário, chá de bebê, chá revelação, chá de panela, casamento, 15 anos, formatura e confraternização, com ilustrações provisórias em `img/tipos/` que a equipe troca pelas fotos das festas reais no **Designer**), diferenciais, perguntas frequentes e chamada final para o **WhatsApp** (orçamento, sem preços). Em tela larga ocupa a largura toda (`body.vitrine`) |
| Link de uma festa | `https://bkservicoss.com.br/bkgameparty/?f=CODIGO` (sem código, o app pede o código da festa) |
| Anfitriões | O mesmo link com `#papais` no final |
| Equipe BK | O endereço com `#equipe` no final (abas **Festas** e **Designer**) |
| Tipos de festa | **Chá de Bebê** (primeiro caso; brincadeiras vindas do app do Chá da Ana Helena). Outros tipos entram depois |
| Cadastro do convidado | Nome, sobrenome e telefone, por festa (sem e-mail e sem senha). O aparelho lembra o cadastro de cada festa |
| Visual | Tela de entrada, painel da equipe, ícone e prévia na identidade do BK Game Party (seção 7); dentro da festa, o tema do tipo (Chá de Bebê = rosa da Ursinha) |
| No site da BK | Cartão **BK Game Party** na seção Sistemas de bkservicoss.com.br (etiqueta "Em desenvolvimento" até o lançamento) |
| Barra superior | Na página do produto e no painel da equipe: fundo claro, símbolo e **BK GAME PARTY** nas cores do logo (BK e PARTY em roxo, GAME em coral) e o botão **BK Serviços ↗** (abre bkservicoss.com.br em nova aba). Dentro de uma festa: nome e data da festa e o botão **Brincadeiras** |
| Prévia no WhatsApp | Metatags `og:`/`twitter:` no `index.html` com `previa.png` (1200 × 630), editáveis na Área da Equipe em *Comunicação → Link de divulgação* (site **BK Game Party**) e gravadas pela rotina *Prévia do WhatsApp* |

## 2. Como funciona uma festa

| Passo | Quem | Onde |
|---|---|---|
| 1. Criar a festa (nome, código do link, nome do bebê, menina ou menino, data) | Equipe BK | `#equipe` → **+ Nova festa** |
| 2. Liberar login e senha de cada anfitrião (quantos forem precisos) | Equipe BK | `#equipe` → cartão da festa → **Liberar acesso** |
| 3. Enviar aos anfitriões o link dos anfitriões, o login e a senha | Equipe BK | Botão **Copiar link dos anfitriões** |
| 4. Ajustar as perguntas do Show do Bebezão e testar as brincadeiras | Anfitriões | Área dos Papais |
| 5. Mandar o link dos convidados no grupo da festa | Anfitriões | Botão **Copiar link dos convidados** (no painel da equipe) |
| 6. Liberar cada brincadeira na hora e conduzir os jogos | Anfitriões | Área dos Papais |
| 7. Encerrar a festa (ninguém mais se cadastra) | Equipe BK | `#equipe` → **Editar** → desligar **Festa ativa** |

Ao criar a festa, o banco copia para ela o conteúdo do modelo do tipo: brincadeiras, 100 palavras da Palavra Secreta, 400 palavras da Mímica (8 temas), 200 prendas da Batata-Quente e as perguntas do Show do Bebezão. Também cria 3 **bonecos de teste** para o modo teste da Batata-Quente. Cada festa tem os seus dados: nada se mistura entre festas nem com o app do Chá da Ana Helena.

## 3. Brincadeiras do Chá de Bebê

Iguais às do app do Chá da Ana Helena, agora por festa e com **nomes pela função** (no Chá da Ana Helena eles tinham nomes exclusivos, como "BET da Helena" e "Show do Bebezão"). Os anfitriões de cada festa podem **renomear** cada jogo e trocar a descrição na Área dos Papais → Brincadeiras → **Renomear** (botão **Nome padrão** volta ao nome original). Cada jogo tem o botão **?** com o tutorial (aparece sozinho na primeira vez). Os textos usam o nome do bebê da festa (ex.: "Para a Ana Helena", "Para o Pedro").

| Brincadeira | Como funciona | Liberação |
|---|---|---|
| **Palpite do Nascimento** | Caça-níquel: o convidado digita altura (cm) e peso (kg), confirma e gira. Uma aposta por pessoa, com som de roleta e botão de som | Sempre liberada |
| **Mural de Recados** | Dois recados de até 500 caracteres: para o bebê e para os papais. Dá para voltar e editar | Sempre liberada |
| **Palavra Secreta** | Cada convidado recebe uma palavra única; os papais sorteiam só entre as palavras que estão com alguém. Ganha a última que não saiu | Pelos papais |
| **Verdadeiro ou Falso** | Verdadeiro ou falso ao vivo, todos contra todos. Começa com 20 afirmações (1 a 12 são **modelos sobre a família**, para os papais trocarem; 13 a 20 são curiosidades sobre bebês). Os papais podem editar, criar até 30 e apagar a última. Classificação: acertos › maior sequência › quem errou pela primeira vez mais tarde | Pelos papais |
| **Mímica** | 4 a 8 duplas, roleta de 8 temas no celular de quem faz a mímica, 60 segundos, papais marcam Acertou ou Pulou | Pelos papais |
| **Batata-Quente** | Inscrição, batata sorteada com prenda, papais decidem Cumpriu / Não cumpriu, estoura em 1 min 30 s. Fica quem sobrar | Pelos papais |

## 4. Área dos Papais

Acesso pelo link **Área dos Papais** no rodapé da festa ou pelo link com `#papais`. Entra com **login e senha** liberados pela equipe BK; a sessão fica salva no aparelho por 30 dias (botão **Sair** desconecta). Depois de 5 erros, o login da festa fica bloqueado por 5 minutos.

| Aba | O que faz |
|---|---|
| Apostas | Cadastrados e apostas, busca e exclusão (dois toques no ×) |
| Resultado | Altura e peso de nascimento: quem acertou os dois (ganha), só a altura, só o peso e os mais perto |
| Mensagens | Todas as mensagens e o botão **Copiar todas** |
| Palavra Secreta | Sortear, ver quem tem cada palavra, recomeçar com as mesmas palavras ou embaralhando |
| Show do Bebezão | Soltar pergunta → soltar resposta → próxima → encerrar; contagem ao vivo, classificação e editor de perguntas |
| Mímica | Montar duplas, chamar a dupla, roleta, 60 segundos, Acertou/Pulou, encerrar, reabrir, recomeçar e modo teste |
| Batata-Quente | Rodadas, Cumpriu/Não cumpriu, eliminados, modo teste com bonecos e recomeçar |
| Brincadeiras | Liberar ou bloquear cada brincadeira e **Renomear** (nome de até 40 caracteres e descrição de até 160) |
| Ajustes | Abrir ou encerrar as apostas da BET, ver quem tem acesso à festa, trocar a própria senha (pede a atual) e sair |

## 5. Painel da equipe BK

Fica no próprio app, em `#equipe`, com duas abas: **Festas** (criar festas e liberar anfitriões) e **Designer** (trocar as fotos da página do produto). Usa a sessão da **Área da Equipe** da BK: é preciso ter entrado na Área da Equipe (bkservicoss.com.br/equipe/) no mesmo navegador. Só abre para quem tem permissão em **Módulos** da BK (`equipe.pode('modulos','bk')`) e, para quem usa autenticador, com o código de 2FA confirmado.

| Função | Como |
|---|---|
| Criar ou editar festa | Nome, código do link (sugerido a partir do nome), nome do bebê, menina ou menino, data e **Festa ativa** |
| Liberar acesso | Nome, login e senha do anfitrião; quantos anfitriões forem precisos |
| Trocar senha ou desligar acesso | **Editar / nova senha** e a chave de cada anfitrião. Senha nova ou acesso desligado desconectam os aparelhos dele |
| Links | **Copiar link dos convidados**, **Copiar link dos anfitriões** e **Abrir ↗** |

Se a sessão da Área da Equipe expirar, o painel pede para abrir a Área da Equipe (ela renova a sessão) e voltar.

## 6. Estado do projeto

| Parte | Situação |
|---|---|
| Banco: tabelas e modelos (`001`, `002`) | Aplicados |
| Banco: funções (`003`) | Aplicadas em parte; falta a parte dos anfitriões (ver Pendências) |
| Prévia na Área da Equipe (`004` + migração 013 do site da BK) | Aplicada |
| Nomes dos jogos pela função (`005`) | Aplicada |
| App (`index.html`) | Pronto |
| GitHub Pages | A ligar (seção 8) |

## 7. Identidade visual

<p align="center"><img src="marca/logo.png" alt="Logo do BK Game Party" width="260"></p>

Explosão de confete colorida, três balões e a galera de braços erguidos em volta do letreiro **BK / GAME / PARTY**. Desenho original, inspirado nas referências de festa enviadas pelo dono.

| Cor | Código | Uso |
|---|---|---|
| Coral | `#EF4B2C` | Botões, "GAME", destaques |
| Roxo | `#5B2E83` | Títulos, "BK" e "PARTY", texto forte |
| Amarelo | `#F6C23A` | Confete e balão |
| Azul | `#5DB7E5` | Confete e balão |
| Verde | `#9CC23A` | Confete |
| Laranja BK | `#E47800` | Confete (liga com a marca BK) |
| Creme | `#FFF8EE` | Fundo |

| Arquivo | Uso |
|---|---|
| `marca/logo.svg` / `marca/logo.png` | Logo completo (PNG 1200 px, fundo transparente) |
| `marca/simbolo.svg` | Símbolo sem texto (ícone da barra e do navegador) |
| `marca/gerar.py` | Desenha os dois SVG (rodar no Codespaces: `python3 marca/gerar.py marca`) |
| `icone.png`, `previa.png` | Ícone 512 × 512 e prévia do link 1200 × 630 |

Fonte dos títulos: Montserrat ExtraBold Itálico (a mesma da marca BK). Dentro de cada festa vale o tema do tipo; a identidade do BK Game Party aparece na entrada, no painel da equipe, no ícone e na prévia do WhatsApp.

## 8. Configuração

| Item | Valor |
|---|---|
| Hospedagem | GitHub Pages, ramo `main`, pasta raiz |
| Supabase | Projeto **BK Serviços & Sistemas** (`nmrxdymgxqlgrgeizgso`), região São Paulo |
| Chave usada no app | Chave pública `anon` (pública por natureza; o acesso real é decidido pelas funções do banco) |
| Rotina | **Prévia do WhatsApp** (`.github/workflows/divulgacao.yml`), a cada 30 min, site `gameparty` |

Para publicar: **Settings → Pages → Build and deployment → Source: Deploy from a branch → Branch: `main` / `(root)` → Save.**

## 9. Banco de dados

Tabelas `gp_*` no esquema `public`, com RLS ligada e **sem acesso direto** para `anon`/`authenticated`. Tudo passa por funções `gp_*` no esquema **`equipe`** (o exposto pela API deste projeto); o app envia `Content-Profile: equipe`. Funções internas `gp__*` ficam no `public`, sem permissão de execução pela API.

| Tabela | Conteúdo |
|---|---|
| `gp_festas` | Código, nome, tipo, nome do bebê, artigo (a/o), data, ativa, apostas abertas, resultado e bloqueio por tentativas |
| `gp_anfitrioes` | Login e hash bcrypt da senha de cada anfitrião, por festa |
| `gp_sessoes` | Hash (sha256) do token de cada sessão de anfitrião e validade (30 dias) |
| `gp_convidados` | Convidados por festa (telefone único dentro da festa; `teste = true` para os bonecos) |
| `gp_brincadeiras` | Brincadeiras de cada festa e se estão liberadas |
| `gp_palpites`, `gp_mensagens` | BET e Mensagem de Carinho |
| `gp_ps_palavras`, `gp_ps_atribuicoes`, `gp_ps_sorteios`, `gp_ps_jogo` | Palavra Secreta |
| `gp_sb_perguntas`, `gp_sb_respostas`, `gp_sb_jogo` | Show do Bebezão |
| `gp_mm_palavras`, `gp_mm_duplas`, `gp_mm_rodadas`, `gp_mm_lances`, `gp_mm_jogo` | Mímica |
| `gp_bq_prendas`, `gp_bq_participantes`, `gp_bq_jogo` | Batata-Quente |
| `gp_mod_*` | Modelos de cada tipo de festa (brincadeiras, palavras, prendas e perguntas), copiados para a festa na criação |

| Função (esquema `equipe`) | Uso |
|---|---|
| `gp_festa(codigo)`, `gp_cadastrar(festa, nome, sobrenome, telefone)`, `gp_estado(convidado)` | Entrada, cadastro e estado do convidado |
| `gp_palpitar`, `gp_msg_minha`, `gp_msg_salvar` | BET e Mensagem de Carinho |
| `gp_ps_estado`, `gp_ps_pegar`, `gp_sb_estado`, `gp_sb_responder`, `gp_mm_estado`, `gp_mm_girar`, `gp_bq_estado`, `gp_bq_participar` | Jogos do convidado |
| `gp_anf_entrar(festa, login, senha)`, `gp_anf_sair(token)`, `gp_admin_trocar_senha(token, atual, nova)` | Sessão do anfitrião |
| `gp_admin_*` (painel, brincadeira, brincadeira_nome, excluir, palpites, resultado, mensagens, ps, sb, mm, bq) | Área dos Papais (recebem o token) |
| `gp_equipe_festas()`, `gp_equipe_salvar_festa(...)`, `gp_equipe_anfitriao(...)` | Painel da equipe (só usuário logado da equipe BK) |

## 10. Estrutura do repositório

```
bkgameparty/
├── index.html                  # o app inteiro (telas, estilos e script)
├── previa.png                  # prévia do link (1200 × 630)
├── icone.png                   # ícone do app (512 × 512)
├── marca/                      # logo.svg, logo.png, simbolo.svg e gerar.py (identidade visual)
├── img/jogos/                  # telas dos jogos para a página do produto (capturas com dados de exemplo)
├── img/tipos/                  # ilustrações provisórias dos tipos de festa (trocadas no Designer)
├── supabase/
│   ├── 001_tabelas.sql         # tabelas gp_*
│   ├── 002_modelos.sql         # conteúdo do modelo Chá de Bebê
│   ├── 003_funcoes.sql         # funções gp_* e permissões
│   ├── 004_divulgacao.sql      # linha da prévia na Área da Equipe
│   ├── 005_nomes_genericos.sql # nomes dos jogos pela função
│   └── 006_fotos_pagina.sql    # fotos da página trocadas no Designer
├── .github/
│   ├── divulgacao.py           # cópia igual de ferramentas/divulgacao.py do site da BK
│   └── workflows/divulgacao.yml # rotina Prévia do WhatsApp
├── .nojekyll                   # serve os arquivos como estão no Pages
├── CLAUDE.md                   # instruções do projeto para o Claude
└── README.md
```

## 11. Segurança

| Ponto | Como está |
|---|---|
| Senhas dos anfitriões | Só como hash bcrypt no banco; criadas pela equipe BK |
| Sessões | Token aleatório no aparelho; no banco só o hash. Expira em 30 dias; senha nova ou acesso desligado derrubam as sessões |
| Tentativas erradas | 5 erros bloqueiam o login da festa por 5 minutos |
| Painel da equipe | Só com sessão da Área da Equipe, permissão em Módulos da BK e 2FA confirmado (quem usa autenticador) |
| Dados dos convidados | Telefones só aparecem para os anfitriões da própria festa |
| Acesso às tabelas | Bloqueado; só as funções respondem, sempre dentro da festa certa |

### Designer (fotos da página)

Em `#equipe` → **Designer** aparecem todas as imagens da página marcadas com `data-foto` (hoje, os oito tipos de festa). **Trocar foto** reduz a imagem para até 1600 px, envia para o bucket `equipe-site` (pasta `gameparty/`) e grava o endereço na tabela `gp_pagina_fotos` (`equipe.gp_equipe_foto`). A página lê as fotos com `equipe.gp_pagina_fotos()` ao abrir; sem foto trocada, usa a imagem padrão do repositório. **Voltar ao padrão** devolve a ilustração original. Só quem tem o módulo BK na Área da Equipe consegue enviar.

## 12. Pendências

- [x] Criar o repositório e copiar as brincadeiras do Chá da Ana Helena
- [x] Tabelas e modelos no Supabase (`001`, `002`)
- [ ] Aplicar a parte dos anfitriões das funções (`003`, a partir de `gp_anf_entrar`) e a atualização do `gp__equipe_ok` (2FA). O conector do Supabase pede confirmação porque há `delete` nas funções
- [x] Aplicar `004_divulgacao.sql` (prévia do BK Game Party na Área da Equipe)
- [x] Nomes dos jogos pela função e opção de renomear (`005`; a função `gp_admin_brincadeira_nome` entra junto com a parte dos anfitriões)
- [ ] Ligar o GitHub Pages (seção 8)
- [ ] Criar a primeira festa de teste no `#equipe` e um anfitrião
- [ ] Testar todas as brincadeiras com dois ou três celulares
- [ ] Mímica: o tema "Menina" vem do modelo do Chá da Ana Helena; para chá de menino, criar o tema "Menino"
- [x] Identidade visual do BK Game Party (logo, cores, ícone e prévia)
- [ ] Próximos tipos de festa (aniversário, casamento…)
- [ ] Trocar as ilustrações de "Para todo tipo de festa" pelas fotos das festas reais (`#equipe` → **Designer**)

<p align="center"><sub>Projeto privado · BK Serviços &amp; Sistemas</sub></p>
