-- BK Game Party · 001: tabelas gp_* (uma festa por linha em gp_festas; tudo o mais leva festa_id).
-- Todas no esquema public, com RLS ligada e sem acesso direto: só as funções do 003 falam com elas.

-- FESTAS E ANFITRIÕES ---------------------------------------------------------
create table if not exists public.gp_festas (
  id uuid primary key default gen_random_uuid(),
  codigo text not null unique check (codigo ~ '^[a-z0-9]([a-z0-9-]{1,38})[a-z0-9]$'),
  nome text not null check (char_length(nome) between 3 and 80),
  tipo text not null default 'cha-de-bebe' check (tipo in ('cha-de-bebe')),
  homenageado text not null default '' check (char_length(homenageado) <= 60),
  artigo text not null default 'a' check (artigo in ('a','o')),
  data date,
  ativa boolean not null default true,
  palpites_abertos boolean not null default true,
  resultado_altura_mm integer,
  resultado_peso_g integer,
  falhas integer not null default 0,
  bloqueado_ate timestamptz,
  criado_em timestamptz not null default now(),
  criado_por uuid
);

create table if not exists public.gp_anfitrioes (
  id uuid primary key default gen_random_uuid(),
  festa_id uuid not null references public.gp_festas(id) on delete cascade,
  nome text not null check (char_length(nome) between 2 and 60),
  login text not null check (login ~ '^[a-z0-9._-]{3,30}$'),
  senha_hash text not null,
  ativo boolean not null default true,
  criado_em timestamptz not null default now(),
  unique (festa_id, login)
);

create table if not exists public.gp_sessoes (
  token_hash text primary key,
  anfitriao_id uuid not null references public.gp_anfitrioes(id) on delete cascade,
  criado_em timestamptz not null default now(),
  expira_em timestamptz not null
);
create index if not exists gp_sessoes_anf on public.gp_sessoes(anfitriao_id);

-- CONVIDADOS E BRINCADEIRAS ----------------------------------------------------
create table if not exists public.gp_convidados (
  id uuid primary key default gen_random_uuid(),
  festa_id uuid not null references public.gp_festas(id) on delete cascade,
  nome text not null, sobrenome text not null, telefone text not null,
  criado_em timestamptz not null default now(),
  teste boolean not null default false,
  unique (festa_id, telefone)
);
create index if not exists gp_convidados_festa on public.gp_convidados(festa_id);

create table if not exists public.gp_brincadeiras (
  festa_id uuid not null references public.gp_festas(id) on delete cascade,
  id text not null, nome text not null, descricao text not null default '',
  liberada boolean not null default false, sempre boolean not null default false, ordem integer not null default 0,
  primary key (festa_id, id)
);

create table if not exists public.gp_palpites (
  convidado_id uuid primary key references public.gp_convidados(id) on delete cascade,
  festa_id uuid not null references public.gp_festas(id) on delete cascade,
  altura_mm integer not null, peso_g integer not null,
  criado_em timestamptz not null default now()
);

create table if not exists public.gp_mensagens (
  convidado_id uuid primary key references public.gp_convidados(id) on delete cascade,
  festa_id uuid not null references public.gp_festas(id) on delete cascade,
  para_homenageado text not null default '' check (char_length(para_homenageado) <= 500),
  para_anfitrioes text not null default '' check (char_length(para_anfitrioes) <= 500),
  criado_em timestamptz not null default now(), atualizado_em timestamptz not null default now()
);

-- PALAVRA SECRETA --------------------------------------------------------------
create table if not exists public.gp_ps_palavras (
  festa_id uuid not null references public.gp_festas(id) on delete cascade,
  palavra text not null, ordem integer not null,
  primary key (festa_id, palavra)
);
create table if not exists public.gp_ps_atribuicoes (
  convidado_id uuid primary key references public.gp_convidados(id) on delete cascade,
  festa_id uuid not null, palavra text not null,
  criado_em timestamptz not null default now(),
  unique (festa_id, palavra),
  foreign key (festa_id, palavra) references public.gp_ps_palavras(festa_id, palavra) on delete cascade
);
create table if not exists public.gp_ps_sorteios (
  festa_id uuid not null, ordem integer not null, palavra text not null,
  sorteado_em timestamptz not null default now(),
  primary key (festa_id, ordem), unique (festa_id, palavra),
  foreign key (festa_id, palavra) references public.gp_ps_palavras(festa_id, palavra) on delete cascade
);
create table if not exists public.gp_ps_jogo (
  festa_id uuid primary key references public.gp_festas(id) on delete cascade,
  status text not null default 'aberto' check (status in ('aberto','em_jogo','fim')),
  rodada integer not null default 1
);

-- SHOW (VERDADEIRO OU FALSO) ---------------------------------------------------
create table if not exists public.gp_sb_perguntas (
  festa_id uuid not null references public.gp_festas(id) on delete cascade,
  ordem integer not null check (ordem between 1 and 30),
  texto text not null, correta char(1) not null check (correta in ('V','F')), explicacao text not null default '',
  primary key (festa_id, ordem)
);
create table if not exists public.gp_sb_respostas (
  convidado_id uuid not null references public.gp_convidados(id) on delete cascade,
  ordem integer not null, letra char(1) not null check (letra in ('V','F')),
  respondido_em timestamptz not null default now(),
  primary key (convidado_id, ordem)
);
create table if not exists public.gp_sb_jogo (
  festa_id uuid primary key references public.gp_festas(id) on delete cascade,
  status text not null default 'aguardando' check (status in ('aguardando','pergunta','revelada','fim')),
  atual integer not null default 0, revelada_ate integer not null default 0
);

-- MÍMICA -----------------------------------------------------------------------
create table if not exists public.gp_mm_palavras (
  id serial primary key,
  festa_id uuid not null references public.gp_festas(id) on delete cascade,
  tema text not null, palavra text not null, usos integer not null default 0,
  unique (festa_id, tema, palavra)
);
create table if not exists public.gp_mm_duplas (
  id serial primary key,
  festa_id uuid not null references public.gp_festas(id) on delete cascade,
  ordem integer not null,
  membro1 uuid not null references public.gp_convidados(id) on delete cascade,
  membro2 uuid not null references public.gp_convidados(id) on delete cascade,
  ativa boolean not null default true
);
create table if not exists public.gp_mm_rodadas (
  id serial primary key,
  festa_id uuid not null references public.gp_festas(id) on delete cascade,
  dupla_id integer not null references public.gp_mm_duplas(id) on delete cascade,
  mimico_id uuid not null references public.gp_convidados(id) on delete cascade,
  tema text, fim_em timestamptz, criado_em timestamptz not null default now(),
  geracao integer not null default 1, cancelada boolean not null default false
);
create table if not exists public.gp_mm_lances (
  id serial primary key,
  rodada_id integer not null references public.gp_mm_rodadas(id) on delete cascade,
  palavra_id integer not null references public.gp_mm_palavras(id) on delete cascade,
  resultado text check (resultado in ('acertou','pulou')),
  criado_em timestamptz not null default now()
);
create table if not exists public.gp_mm_jogo (
  festa_id uuid primary key references public.gp_festas(id) on delete cascade,
  status text not null default 'config' check (status in ('config','pronto','roleta','tema','jogando','fim')),
  rodada_atual integer, geracao integer not null default 1, permite_repetidas boolean not null default false
);

-- BATATA-QUENTE ----------------------------------------------------------------
create table if not exists public.gp_bq_prendas (
  id serial primary key,
  festa_id uuid not null references public.gp_festas(id) on delete cascade,
  tema text not null, texto text not null, usos integer not null default 0,
  unique (festa_id, texto)
);
create table if not exists public.gp_bq_participantes (
  festa_id uuid not null references public.gp_festas(id) on delete cascade,
  geracao integer not null,
  convidado_id uuid not null references public.gp_convidados(id) on delete cascade,
  entrou_em timestamptz not null default now(),
  eliminado_rodada integer, prenda text, motivo text check (motivo in ('prenda','batata')), eliminado_em timestamptz,
  primary key (festa_id, geracao, convidado_id)
);
create table if not exists public.gp_bq_jogo (
  festa_id uuid primary key references public.gp_festas(id) on delete cascade,
  status text not null default 'inscricao' check (status in ('inscricao','aguardando','rodando','prenda','explodiu','fim')),
  geracao integer not null default 1, rodada integer not null default 0,
  portador uuid references public.gp_convidados(id) on delete set null,
  inicio timestamptz, fim_em timestamptz, passes integer not null default 0,
  perdedor uuid references public.gp_convidados(id) on delete set null,
  prenda_id integer references public.gp_bq_prendas(id) on delete set null,
  ultimo_tema text, teste boolean not null default false, duracao integer not null default 90, passou_em timestamptz
);

-- MODELOS (conteúdo de cada tipo de festa, copiado para a festa quando ela é criada) --
create table if not exists public.gp_mod_brincadeiras (tipo text not null, id text not null, nome text not null, descricao text not null default '', sempre boolean not null default false, ordem integer not null, primary key (tipo, id));
create table if not exists public.gp_mod_ps_palavras (tipo text not null, palavra text not null, ordem integer not null, primary key (tipo, palavra));
create table if not exists public.gp_mod_mm_palavras (tipo text not null, tema text not null, palavra text not null, primary key (tipo, tema, palavra));
create table if not exists public.gp_mod_bq_prendas (tipo text not null, tema text not null, texto text not null, primary key (tipo, texto));
create table if not exists public.gp_mod_sb_perguntas (tipo text not null, ordem integer not null, texto text not null, correta char(1) not null check (correta in ('V','F')), explicacao text not null default '', primary key (tipo, ordem));

-- trancar tudo
do $$ declare t text; begin
  for t in select tablename from pg_tables where schemaname = 'public' and tablename like 'gp\_%' loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
  end loop;
end $$;
