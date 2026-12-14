-- BK Game Party · 003: funções.
-- Chamáveis pela API: esquema "equipe" (o único exposto neste projeto), prefixo gp_. O app manda Content-Profile: equipe.
-- Internas: esquema public, prefixo gp__, sem execução para anon/authenticated.
-- Convidado: identificado pelo id (uuid) dele; a festa vem do cadastro.
-- Anfitrião: entra com código da festa + login + senha e recebe um token de sessão (30 dias); o banco guarda só o hash.
-- Equipe BK: usa a sessão da Área da Equipe (Supabase Auth) e precisa de equipe.pode('modulos','bk').

-- ============================================================ INTERNAS
create or replace function public.gp__err(p text) returns json language sql immutable as $$ select json_build_object('ok', false, 'erro', p) $$;

create or replace function public.gp__txt(p_festa uuid, p text) returns text
language sql stable security definer set search_path = public as $$
  select replace(replace(replace(p,
    '{do_bebe}', case when f.artigo = 'o' then 'do ' else 'da ' end || f.homenageado),
    '{o_bebe}', f.artigo || ' ' || f.homenageado),
    '{bebe}', f.homenageado)
  from gp_festas f where f.id = p_festa
$$;

create or replace function public.gp__festa_de(p_convidado uuid) returns uuid
language sql stable security definer set search_path = public as $$ select festa_id from gp_convidados where id = p_convidado $$;

create or replace function public.gp__anf(p_token text) returns public.gp_anfitrioes
language sql stable security definer set search_path = public, extensions as $$
  select a.* from gp_sessoes s join gp_anfitrioes a on a.id = s.anfitriao_id
  where s.token_hash = encode(digest(coalesce(p_token,''), 'sha256'), 'hex') and s.expira_em > now() and a.ativo
$$;

-- Equipe: permissão em Módulos da BK e, se a pessoa tem autenticador (2FA), sessão já confirmada com o código (aal2).
create or replace function public.gp__equipe_ok() returns boolean
language sql stable security definer set search_path = equipe, public as $$
  select auth.uid() is not null and coalesce(equipe.pode('modulos', 'bk'), false)
    and (coalesce(auth.jwt() ->> 'aal', '') = 'aal2'
         or not exists(select 1 from auth.mfa_factors m where m.user_id = auth.uid() and m.status = 'verified'))
$$;

create or replace function public.gp__semear(p_festa uuid) returns void
language plpgsql security definer set search_path = public as $$
declare t text; i int;
begin
  select tipo into t from gp_festas where id = p_festa;
  insert into gp_brincadeiras(festa_id, id, nome, descricao, liberada, sempre, ordem)
    select p_festa, m.id, gp__txt(p_festa, m.nome), gp__txt(p_festa, m.descricao), m.sempre, m.sempre, m.ordem from gp_mod_brincadeiras m where m.tipo = t on conflict do nothing;
  insert into gp_ps_palavras(festa_id, palavra, ordem) select p_festa, palavra, ordem from gp_mod_ps_palavras where tipo = t on conflict do nothing;
  insert into gp_mm_palavras(festa_id, tema, palavra) select p_festa, tema, palavra from gp_mod_mm_palavras where tipo = t on conflict do nothing;
  insert into gp_bq_prendas(festa_id, tema, texto) select p_festa, tema, texto from gp_mod_bq_prendas where tipo = t on conflict do nothing;
  insert into gp_sb_perguntas(festa_id, ordem, texto, correta, explicacao)
    select p_festa, ordem, gp__txt(p_festa, texto), correta, explicacao from gp_mod_sb_perguntas where tipo = t on conflict do nothing;
  insert into gp_ps_jogo(festa_id) values (p_festa) on conflict do nothing;
  insert into gp_sb_jogo(festa_id) values (p_festa) on conflict do nothing;
  insert into gp_mm_jogo(festa_id) values (p_festa) on conflict do nothing;
  insert into gp_bq_jogo(festa_id) values (p_festa) on conflict do nothing;
  for i in 1..3 loop
    insert into gp_convidados(festa_id, nome, sobrenome, telefone, teste) values (p_festa, 'Boneco', 'de Teste ' || i, '000000000' || i, true) on conflict do nothing;
  end loop;
end $$;

-- Batata-Quente
create or replace function public.gp__bq_prenda(p_festa uuid) returns integer
language plpgsql security definer set search_path = public as $$
declare ult text; t text; p int;
begin
  select ultimo_tema into ult from gp_bq_jogo where festa_id = p_festa;
  select x into t from (select distinct tema x from gp_bq_prendas where festa_id = p_festa) s where x is distinct from ult order by random() limit 1;
  select id into p from gp_bq_prendas where festa_id = p_festa and tema = t order by usos, random() limit 1;
  update gp_bq_prendas set usos = usos + 1 where id = p;
  update gp_bq_jogo set ultimo_tema = t where festa_id = p_festa;
  return p;
end $$;

create or replace function public.gp__bq_eliminar(p_festa uuid, p_quem uuid, p_motivo text, p_prenda text) returns integer
language plpgsql security definer set search_path = public as $$
declare j gp_bq_jogo; n int;
begin
  select * into j from gp_bq_jogo where festa_id = p_festa;
  update gp_bq_participantes set eliminado_rodada = j.rodada, motivo = p_motivo, prenda = p_prenda, eliminado_em = clock_timestamp()
    where festa_id = p_festa and geracao = j.geracao and convidado_id = p_quem and eliminado_rodada is null;
  select count(*) into n from gp_bq_participantes where festa_id = p_festa and geracao = j.geracao and eliminado_rodada is null;
  return n;
end $$;

create or replace function public.gp__bq_entregar(p_festa uuid, p_excluir uuid) returns void
language plpgsql security definer set search_path = public as $$
declare j gp_bq_jogo; prox uuid; p int;
begin
  select * into j from gp_bq_jogo where festa_id = p_festa;
  select convidado_id into prox from gp_bq_participantes
    where festa_id = p_festa and geracao = j.geracao and eliminado_rodada is null and convidado_id is distinct from p_excluir order by random() limit 1;
  p := gp__bq_prenda(p_festa);
  update gp_bq_jogo set portador = prox, prenda_id = p, passes = j.passes + 1, passou_em = clock_timestamp() where festa_id = p_festa;
end $$;

create or replace function public.gp__bq_tick(p_festa uuid) returns void
language plpgsql security definer set search_path = public as $$
declare j gp_bq_jogo; n int;
begin
  select * into j from gp_bq_jogo where festa_id = p_festa;
  if j.status <> 'rodando' or clock_timestamp() < j.fim_em then return; end if;
  select * into j from gp_bq_jogo where festa_id = p_festa for update;
  if j.status = 'rodando' and clock_timestamp() >= j.fim_em then
    n := gp__bq_eliminar(p_festa, j.portador, 'batata', null);
    update gp_bq_jogo set status = case when n <= 1 then 'fim' else 'explodiu' end, perdedor = j.portador, portador = null, prenda_id = null where festa_id = p_festa;
  end if;
end $$;

create or replace function public.gp__bq_comum(p_festa uuid) returns json
language plpgsql security definer set search_path = public as $$
declare j gp_bq_jogo; nt int; na int; camp json;
begin
  select * into j from gp_bq_jogo where festa_id = p_festa;
  select count(*), count(*) filter (where eliminado_rodada is null) into nt, na from gp_bq_participantes where festa_id = p_festa and geracao = j.geracao;
  if j.status = 'fim' then
    select json_build_object('id', c.id, 'nome', c.nome || ' ' || c.sobrenome) into camp
      from gp_bq_participantes p join gp_convidados c on c.id = p.convidado_id where p.festa_id = p_festa and p.geracao = j.geracao and p.eliminado_rodada is null limit 1;
  end if;
  return json_build_object(
    'status', j.status, 'rodada', j.rodada, 'agora', floor(extract(epoch from clock_timestamp()) * 1000),
    'inicio', case when j.inicio is not null then floor(extract(epoch from j.inicio) * 1000) end,
    'fim_em', case when j.fim_em is not null then floor(extract(epoch from j.fim_em) * 1000) end,
    'passes', j.passes,
    'portador', case when j.status = 'rodando' then (select json_build_object('id', id, 'nome', nome || ' ' || sobrenome) from gp_convidados where id = j.portador) end,
    'prenda', case when j.status = 'rodando' then (select texto from gp_bq_prendas where id = j.prenda_id) end,
    'estourou', case when j.status in ('explodiu','fim') and j.perdedor is not null then (select json_build_object('id', id, 'nome', nome || ' ' || sobrenome) from gp_convidados where id = j.perdedor) end,
    'saiu_rodada', (select coalesce(json_agg(json_build_object('id', c.id, 'nome', c.nome || ' ' || c.sobrenome, 'motivo', p.motivo, 'prenda', p.prenda) order by p.eliminado_em), '[]')
      from gp_bq_participantes p join gp_convidados c on c.id = p.convidado_id where p.festa_id = p_festa and p.geracao = j.geracao and p.eliminado_rodada = j.rodada and j.rodada > 0),
    'participantes', nt, 'ativos', na, 'campeao', camp);
end $$;

-- Mímica
create or replace function public.gp__mm_placar(p_festa uuid) returns json
language sql security definer set search_path = public as $$
  select coalesce(json_agg(x order by x.acertos desc, x.ordem), '[]') from (
    select d.id, d.ordem, c1.nome || ' & ' || c2.nome as nome,
      (select count(*) from gp_mm_rodadas r join gp_mm_lances l on l.rodada_id = r.id
        where r.dupla_id = d.id and not r.cancelada and r.geracao = (select geracao from gp_mm_jogo where festa_id = p_festa) and l.resultado = 'acertou')::int as acertos,
      (select count(*) from gp_mm_rodadas r where r.dupla_id = d.id and not r.cancelada and r.geracao = (select geracao from gp_mm_jogo where festa_id = p_festa) and r.fim_em is not null)::int as rodadas
    from gp_mm_duplas d join gp_convidados c1 on c1.id = d.membro1 join gp_convidados c2 on c2.id = d.membro2
    where d.festa_id = p_festa and d.ativa) x;
$$;

create or replace function public.gp__mm_comum(p_festa uuid) returns json
language plpgsql security definer set search_path = public as $$
declare j gp_mm_jogo; r gp_mm_rodadas; dn text; mn text;
begin
  select * into j from gp_mm_jogo where festa_id = p_festa;
  select * into r from gp_mm_rodadas where id = j.rodada_atual;
  if r.id is not null then
    select c1.nome || ' & ' || c2.nome into dn from gp_mm_duplas d join gp_convidados c1 on c1.id = d.membro1 join gp_convidados c2 on c2.id = d.membro2 where d.id = r.dupla_id;
    select nome || ' ' || sobrenome into mn from gp_convidados where id = r.mimico_id;
  end if;
  return json_build_object(
    'status', j.status, 'agora', floor(extract(epoch from clock_timestamp()) * 1000),
    'rodada', case when r.id is not null and j.status in ('roleta','tema','jogando') then json_build_object(
        'id', r.id, 'dupla_id', r.dupla_id, 'dupla', dn, 'mimico_id', r.mimico_id, 'mimico', mn, 'tema', r.tema,
        'fim_em', case when r.fim_em is not null then floor(extract(epoch from r.fim_em) * 1000) end,
        'encerrada', r.fim_em is not null and clock_timestamp() >= r.fim_em,
        'acertos', (select count(*) from gp_mm_lances where rodada_id = r.id and resultado = 'acertou'),
        'pulos', (select count(*) from gp_mm_lances where rodada_id = r.id and resultado = 'pulou')) end,
    'placar', gp__mm_placar(p_festa));
end $$;

create or replace function public.gp__mm_sortear(p_rodada integer) returns void
language plpgsql security definer set search_path = public as $$
declare r gp_mm_rodadas; w int;
begin
  select * into r from gp_mm_rodadas where id = p_rodada;
  select p.id into w from gp_mm_palavras p
    where p.festa_id = r.festa_id and p.tema = r.tema and not exists(select 1 from gp_mm_lances l where l.rodada_id = p_rodada and l.palavra_id = p.id)
    order by p.usos, random() limit 1;
  update gp_mm_palavras set usos = usos + 1 where id = w;
  insert into gp_mm_lances(rodada_id, palavra_id) values (p_rodada, w);
end $$;

-- Show
create or replace function public.gp__sb_ranking(p_festa uuid)
returns table(convidado_id uuid, nome text, acertos integer, sequencia integer, primeiro_erro integer, respondidas integer, posicao integer)
language sql security definer set search_path = public as $$
  with j as (select revelada_ate n from gp_sb_jogo where festa_id = p_festa),
  q as (select ordem, correta from gp_sb_perguntas where festa_id = p_festa and ordem <= (select n from j)),
  p as (select distinct r.convidado_id from gp_sb_respostas r join gp_convidados c on c.id = r.convidado_id where c.festa_id = p_festa),
  g as (select p.convidado_id, q.ordem, coalesce(r.letra = q.correta, false) ok, r.letra is not null resp
        from p cross join q left join gp_sb_respostas r on r.convidado_id = p.convidado_id and r.ordem = q.ordem),
  ilhas as (select g.convidado_id, ok, ordem - row_number() over (partition by g.convidado_id, ok order by ordem) grp from g),
  seq as (select t.convidado_id, max(cnt)::int s from (select ilhas.convidado_id, grp, count(*) cnt from ilhas where ok group by ilhas.convidado_id, grp) t group by t.convidado_id),
  base as (select g.convidado_id, count(*) filter (where ok)::int acertos, count(*) filter (where resp)::int respondidas,
             coalesce(min(ordem) filter (where not ok), (select n from j) + 1)::int primeiro_erro
           from g group by g.convidado_id)
  select b.convidado_id, c.nome || ' ' || c.sobrenome, b.acertos, coalesce(s.s, 0), b.primeiro_erro, b.respondidas,
    (rank() over (order by b.acertos desc, coalesce(s.s,0) desc, b.primeiro_erro desc))::int
  from base b join gp_convidados c on c.id = b.convidado_id left join seq s on s.convidado_id = b.convidado_id
  order by 7, 2;
$$;

-- ============================================================ EQUIPE BK
create or replace function equipe.gp_equipe_festas() returns json
language plpgsql stable security definer set search_path = public as $$
begin
  if not gp__equipe_ok() then return gp__err('Acesso só para a equipe da BK com permissão em Módulos.'); end if;
  return json_build_object('ok', true, 'festas', (select coalesce(json_agg(json_build_object(
      'id', f.id, 'codigo', f.codigo, 'nome', f.nome, 'tipo', f.tipo, 'homenageado', f.homenageado, 'artigo', f.artigo,
      'data', f.data, 'ativa', f.ativa, 'criado_em', f.criado_em,
      'convidados', (select count(*) from gp_convidados c where c.festa_id = f.id and not c.teste),
      'anfitrioes', (select coalesce(json_agg(json_build_object('id', a.id, 'nome', a.nome, 'login', a.login, 'ativo', a.ativo) order by a.criado_em), '[]') from gp_anfitrioes a where a.festa_id = f.id))
    order by f.data desc nulls last, f.criado_em desc), '[]') from gp_festas f));
end $$;

create or replace function equipe.gp_equipe_salvar_festa(p_id uuid, p_codigo text, p_nome text, p_homenageado text, p_artigo text, p_data date, p_ativa boolean)
returns json language plpgsql security definer set search_path = public as $$
declare c text := lower(btrim(coalesce(p_codigo,''))); n text := btrim(coalesce(p_nome,'')); h text := btrim(coalesce(p_homenageado,'')); fid uuid;
begin
  if not gp__equipe_ok() then return gp__err('Acesso só para a equipe da BK com permissão em Módulos.'); end if;
  if c !~ '^[a-z0-9]([a-z0-9-]{1,38})[a-z0-9]$' then return gp__err('Código: de 3 a 40 letras minúsculas, números ou hífen (ex.: cha-ana-helena).'); end if;
  if char_length(n) < 3 then return gp__err('Dê um nome para a festa.'); end if;
  if char_length(h) < 2 then return gp__err('Informe o nome do bebê.'); end if;
  if exists(select 1 from gp_festas where codigo = c and id is distinct from p_id) then return gp__err('Já existe uma festa com esse código.'); end if;
  if p_id is null then
    insert into gp_festas(codigo, nome, homenageado, artigo, data, ativa, criado_por)
      values (c, left(n, 80), left(h, 60), coalesce(nullif(p_artigo,''), 'a'), p_data, coalesce(p_ativa, true), auth.uid()) returning id into fid;
    perform gp__semear(fid);
  else
    update gp_festas set codigo = c, nome = left(n, 80), homenageado = left(h, 60), artigo = coalesce(nullif(p_artigo,''), artigo), data = p_data, ativa = coalesce(p_ativa, ativa)
      where id = p_id returning id into fid;
    if fid is null then return gp__err('Festa não encontrada.'); end if;
  end if;
  return json_build_object('ok', true, 'id', fid);
end $$;

create or replace function equipe.gp_equipe_anfitriao(p_festa uuid, p_id uuid, p_nome text, p_login text, p_senha text, p_ativo boolean)
returns json language plpgsql security definer set search_path = public, extensions as $$
declare l text := lower(btrim(coalesce(p_login,''))); n text := btrim(coalesce(p_nome,'')); aid uuid;
begin
  if not gp__equipe_ok() then return gp__err('Acesso só para a equipe da BK com permissão em Módulos.'); end if;
  if not exists(select 1 from gp_festas where id = p_festa) then return gp__err('Festa não encontrada.'); end if;
  if char_length(n) < 2 then return gp__err('Informe o nome do anfitrião.'); end if;
  if l !~ '^[a-z0-9._-]{3,30}$' then return gp__err('Login: de 3 a 30 letras minúsculas, números, ponto, hífen ou sublinhado.'); end if;
  if p_senha is not null and p_senha <> '' and char_length(p_senha) < 6 then return gp__err('A senha precisa ter pelo menos 6 caracteres.'); end if;
  if exists(select 1 from gp_anfitrioes where festa_id = p_festa and login = l and id is distinct from p_id) then return gp__err('Esse login já existe nesta festa.'); end if;
  if p_id is null then
    if coalesce(p_senha,'') = '' then return gp__err('Crie uma senha para o anfitrião.'); end if;
    insert into gp_anfitrioes(festa_id, nome, login, senha_hash, ativo) values (p_festa, left(n,60), l, crypt(p_senha, gen_salt('bf')), coalesce(p_ativo, true)) returning id into aid;
  else
    update gp_anfitrioes set nome = left(n,60), login = l, ativo = coalesce(p_ativo, ativo),
      senha_hash = case when coalesce(p_senha,'') <> '' then crypt(p_senha, gen_salt('bf')) else senha_hash end
      where id = p_id and festa_id = p_festa returning id into aid;
    if aid is null then return gp__err('Anfitrião não encontrado.'); end if;
    -- senha nova ou acesso desligado: derruba as sessões abertas
    if coalesce(p_senha,'') <> '' or p_ativo is false then delete from gp_sessoes where anfitriao_id = aid; end if;
  end if;
  return json_build_object('ok', true, 'id', aid);
end $$;

-- ============================================================ CONVIDADO
create or replace function equipe.gp_festa(p_codigo text) returns json
language sql stable security definer set search_path = public as $$
  select coalesce((select json_build_object('ok', true, 'festa', json_build_object('codigo', codigo, 'nome', nome, 'tipo', tipo, 'homenageado', homenageado, 'artigo', artigo, 'data', data, 'ativa', ativa))
    from gp_festas where codigo = lower(btrim(coalesce(p_codigo,'')))), gp__err('Festa não encontrada. Confira o código ou o link.'));
$$;

create or replace function equipe.gp_cadastrar(p_festa text, p_nome text, p_sobrenome text, p_telefone text) returns json
language plpgsql security definer set search_path = public as $$
declare t text := regexp_replace(coalesce(p_telefone,''), '\D', '', 'g'); f gp_festas; r gp_convidados;
begin
  select * into f from gp_festas where codigo = lower(btrim(coalesce(p_festa,'')));
  if f.id is null then return gp__err('Festa não encontrada. Confira o link.'); end if;
  if not f.ativa then return gp__err('Esta festa já foi encerrada.'); end if;
  if length(trim(coalesce(p_nome,''))) < 2 or length(trim(coalesce(p_sobrenome,''))) < 2 then return gp__err('Informe nome e sobrenome.'); end if;
  if length(t) < 10 or length(t) > 13 then return gp__err('Telefone inválido. Use DDD + número.'); end if;
  select * into r from gp_convidados where festa_id = f.id and telefone = t;
  if not found then
    insert into gp_convidados(festa_id, nome, sobrenome, telefone) values (f.id, left(trim(p_nome),60), left(trim(p_sobrenome),80), t) returning * into r;
  end if;
  return json_build_object('ok', true, 'id', r.id, 'nome', r.nome, 'sobrenome', r.sobrenome);
end $$;

create or replace function equipe.gp_estado(p_convidado uuid) returns json
language sql stable security definer set search_path = public as $$
  select json_build_object(
    'convidado', (select json_build_object('id', c.id, 'nome', c.nome, 'sobrenome', c.sobrenome) from gp_convidados c where c.id = p_convidado),
    'festa', (select json_build_object('codigo', f.codigo, 'nome', f.nome, 'tipo', f.tipo, 'homenageado', f.homenageado, 'artigo', f.artigo, 'data', f.data, 'ativa', f.ativa) from gp_festas f where f.id = gp__festa_de(p_convidado)),
    'palpite', (select json_build_object('altura_mm', altura_mm, 'peso_g', peso_g) from gp_palpites where convidado_id = p_convidado),
    'palpites_abertos', (select palpites_abertos from gp_festas where id = gp__festa_de(p_convidado)),
    'brincadeiras', (select coalesce(json_agg(json_build_object('id', id, 'nome', nome, 'descricao', descricao, 'liberada', liberada or sempre) order by ordem), '[]') from gp_brincadeiras where festa_id = gp__festa_de(p_convidado)));
$$;

create or replace function equipe.gp_palpitar(p_convidado uuid, p_altura_mm integer, p_peso_g integer) returns json
language plpgsql security definer set search_path = public as $$
declare f uuid := gp__festa_de(p_convidado);
begin
  if f is null then return gp__err('Cadastro não encontrado. Faça o cadastro de novo.'); end if;
  if not (select palpites_abertos and ativa from gp_festas where id = f) then return gp__err('Os palpites já foram encerrados.'); end if;
  if p_altura_mm is null or p_altura_mm < 300 or p_altura_mm > 650 then return gp__err('A altura precisa ficar entre 30 e 65 cm.'); end if;
  if p_peso_g is null or p_peso_g < 1000 or p_peso_g > 6000 then return gp__err('O peso precisa ficar entre 1 e 6 kg.'); end if;
  if exists(select 1 from gp_palpites where convidado_id = p_convidado) then return gp__err('Você já registrou seu palpite.'); end if;
  insert into gp_palpites(convidado_id, festa_id, altura_mm, peso_g) values (p_convidado, f, p_altura_mm, p_peso_g);
  return json_build_object('ok', true);
end $$;

create or replace function equipe.gp_msg_minha(p_convidado uuid) returns json
language sql stable security definer set search_path = public as $$
  select json_build_object('para_homenageado', para_homenageado, 'para_anfitrioes', para_anfitrioes, 'atualizado_em', atualizado_em)
  from gp_mensagens where convidado_id = p_convidado;
$$;

create or replace function equipe.gp_msg_salvar(p_convidado uuid, p_para_homenageado text, p_para_anfitrioes text) returns json
language plpgsql security definer set search_path = public as $$
declare a text := btrim(coalesce(p_para_homenageado,'')); b text := btrim(coalesce(p_para_anfitrioes,'')); f uuid := gp__festa_de(p_convidado);
begin
  if f is null then return gp__err('Cadastro não encontrado. Faça o cadastro de novo.'); end if;
  if a = '' and b = '' then return gp__err('Escreva pelo menos uma das mensagens.'); end if;
  if char_length(a) > 500 or char_length(b) > 500 then return gp__err('Cada mensagem pode ter até 500 caracteres.'); end if;
  insert into gp_mensagens(convidado_id, festa_id, para_homenageado, para_anfitrioes) values (p_convidado, f, a, b)
    on conflict (convidado_id) do update set para_homenageado = excluded.para_homenageado, para_anfitrioes = excluded.para_anfitrioes, atualizado_em = now();
  return json_build_object('ok', true);
end $$;

-- Palavra Secreta
create or replace function equipe.gp_ps_estado(p_convidado uuid) returns json
language plpgsql stable security definer set search_path = public as $$
declare f uuid := gp__festa_de(p_convidado);
begin
  return (select json_build_object(
    'liberada', (select liberada from gp_brincadeiras where festa_id = f and id = 'palavra-secreta'),
    'status', j.status, 'rodada', j.rodada,
    'palavra', (select palavra from gp_ps_atribuicoes where convidado_id = p_convidado),
    'sorteios', (select coalesce(json_agg(palavra order by ordem), '[]') from gp_ps_sorteios where festa_id = f),
    'jogadores', (select count(*) from gp_ps_atribuicoes where festa_id = f),
    'ativos', (select count(*) from gp_ps_atribuicoes a where a.festa_id = f and not exists(select 1 from gp_ps_sorteios s where s.festa_id = f and s.palavra = a.palavra)),
    'vencedor', case when j.status = 'fim' then (select json_build_object('nome', c.nome || ' ' || c.sobrenome, 'eu', c.id = p_convidado)
        from gp_ps_atribuicoes a join gp_convidados c on c.id = a.convidado_id
        where a.festa_id = f and not exists(select 1 from gp_ps_sorteios s where s.festa_id = f and s.palavra = a.palavra) limit 1) end)
  from gp_ps_jogo j where j.festa_id = f);
end $$;

create or replace function equipe.gp_ps_pegar(p_convidado uuid) returns json
language plpgsql security definer set search_path = public as $$
declare w text; st text; i int; f uuid := gp__festa_de(p_convidado);
begin
  if f is null then return gp__err('Cadastro não encontrado. Faça o cadastro de novo.'); end if;
  if not (select liberada from gp_brincadeiras where festa_id = f and id = 'palavra-secreta') then return gp__err('Esta brincadeira ainda não foi liberada.'); end if;
  select palavra into w from gp_ps_atribuicoes where convidado_id = p_convidado;
  if w is not null then return json_build_object('ok', true, 'palavra', w); end if;
  select status into st from gp_ps_jogo where festa_id = f;
  if st <> 'aberto' then return gp__err('O sorteio já começou. Você entra na próxima rodada!'); end if;
  for i in 1..8 loop
    select p.palavra into w from gp_ps_palavras p
      where p.festa_id = f and not exists(select 1 from gp_ps_atribuicoes a where a.festa_id = f and a.palavra = p.palavra)
      order by random() limit 1;
    if w is null then return gp__err('Todas as palavras já foram distribuídas.'); end if;
    begin
      insert into gp_ps_atribuicoes(convidado_id, festa_id, palavra) values (p_convidado, f, w);
      return json_build_object('ok', true, 'palavra', w);
    exception when unique_violation then
      select palavra into w from gp_ps_atribuicoes where convidado_id = p_convidado;
      if w is not null then return json_build_object('ok', true, 'palavra', w); end if;
    end;
  end loop;
  return gp__err('Muita gente ao mesmo tempo. Tente de novo.');
end $$;

-- Show
create or replace function equipe.gp_sb_estado(p_convidado uuid) returns json
language plpgsql security definer set search_path = public as $$
declare f uuid := gp__festa_de(p_convidado); j gp_sb_jogo; q gp_sb_perguntas; eu record; n int; tot int;
begin
  select * into j from gp_sb_jogo where festa_id = f;
  select * into q from gp_sb_perguntas where festa_id = f and ordem = j.atual;
  select * into eu from gp__sb_ranking(f) r where r.convidado_id = p_convidado;
  select count(*) into n from (select distinct r.convidado_id from gp_sb_respostas r join gp_convidados c on c.id = r.convidado_id where c.festa_id = f) x;
  select count(*) into tot from gp_sb_perguntas where festa_id = f;
  return json_build_object(
    'liberada', (select liberada from gp_brincadeiras where festa_id = f and id = 'show-bebezao'),
    'status', j.status, 'atual', j.atual, 'total', tot,
    'pergunta', case when j.status in ('pergunta','revelada') then json_build_object('ordem', q.ordem, 'texto', q.texto) end,
    'correta', case when j.status in ('revelada','fim') and j.atual > 0 then q.correta end,
    'explicacao', case when j.status = 'revelada' then q.explicacao end,
    'minha', (select letra from gp_sb_respostas where convidado_id = p_convidado and ordem = j.atual),
    'acertos', coalesce(eu.acertos, 0),
    'final', case when j.status = 'fim' then json_build_object(
        'posicao', eu.posicao, 'jogadores', n, 'acertos', eu.acertos, 'sequencia', eu.sequencia,
        'podio', (select coalesce(json_agg(json_build_object('nome', r.nome, 'acertos', r.acertos, 'posicao', r.posicao)), '[]') from (select * from gp__sb_ranking(f) limit 3) r)) end);
end $$;

create or replace function equipe.gp_sb_responder(p_convidado uuid, p_ordem integer, p_letra text) returns json
language plpgsql security definer set search_path = public as $$
declare f uuid := gp__festa_de(p_convidado); j gp_sb_jogo;
begin
  if p_letra not in ('V','F') then return gp__err('Resposta inválida.'); end if;
  if f is null then return gp__err('Cadastro não encontrado. Faça o cadastro de novo.'); end if;
  select * into j from gp_sb_jogo where festa_id = f for share;
  if j.status <> 'pergunta' or j.atual <> p_ordem then return gp__err('A resposta já foi revelada. Não dá mais para trocar.'); end if;
  insert into gp_sb_respostas(convidado_id, ordem, letra) values (p_convidado, p_ordem, p_letra)
    on conflict (convidado_id, ordem) do update set letra = excluded.letra, respondido_em = now();
  return json_build_object('ok', true, 'letra', p_letra);
end $$;

-- Mímica
create or replace function equipe.gp_mm_estado(p_convidado uuid) returns json
language plpgsql security definer set search_path = public as $$
declare f uuid := gp__festa_de(p_convidado); j gp_mm_jogo; r gp_mm_rodadas; base jsonb; w text; dupla boolean;
begin
  select * into j from gp_mm_jogo where festa_id = f;
  select * into r from gp_mm_rodadas where id = j.rodada_atual;
  base := gp__mm_comum(f)::jsonb;
  select exists(select 1 from gp_mm_duplas d where d.id = r.dupla_id and p_convidado in (d.membro1, d.membro2)) into dupla;
  if j.status = 'jogando' and r.mimico_id = p_convidado and clock_timestamp() < r.fim_em then
    select p.palavra into w from gp_mm_lances l join gp_mm_palavras p on p.id = l.palavra_id
      where l.rodada_id = r.id and l.resultado is null order by l.id desc limit 1;
  end if;
  return (base || jsonb_build_object(
    'liberada', (select liberada from gp_brincadeiras where festa_id = f and id = 'jogo-mimica'),
    'sou_mimico', coalesce(r.mimico_id = p_convidado and j.status in ('roleta','tema','jogando'), false),
    'sou_da_dupla', coalesce(dupla and j.status in ('roleta','tema','jogando'), false),
    'palavra', w))::json;
end $$;

create or replace function equipe.gp_mm_girar(p_convidado uuid) returns json
language plpgsql security definer set search_path = public as $$
declare f uuid := gp__festa_de(p_convidado); j gp_mm_jogo; r gp_mm_rodadas; t text; anterior text; todos text[];
begin
  select * into j from gp_mm_jogo where festa_id = f for update;
  select * into r from gp_mm_rodadas where id = j.rodada_atual;
  if j.status <> 'roleta' then return gp__err('A roleta não está liberada agora.'); end if;
  if r.mimico_id <> p_convidado then return gp__err('Só quem vai fazer a mímica pode girar a roleta.'); end if;
  select array_agg(distinct tema) into todos from gp_mm_palavras where festa_id = f;
  select tema into anterior from gp_mm_rodadas
    where festa_id = f and geracao = j.geracao and not cancelada and tema is not null and id <> r.id order by id desc limit 1;
  -- temas que a dupla já fez e o da rodada anterior ficam fora; temas já usados por outras duplas têm chance menor
  with temas(t) as (select unnest(todos)),
  usados as (select tema, count(*) n from gp_mm_rodadas where festa_id = f and geracao = j.geracao and not cancelada and tema is not null and id <> r.id group by tema),
  da_dupla as (select distinct tema from gp_mm_rodadas where festa_id = f and geracao = j.geracao and not cancelada and tema is not null and dupla_id = r.dupla_id and id <> r.id),
  cand as (select temas.t, case when u.n is null then 1.0 else 0.35 / u.n end peso
           from temas left join usados u on u.tema = temas.t
           where temas.t not in (select tema from da_dupla) and temas.t is distinct from anterior)
  select c.t into t from cand c order by -ln(1 - random()) / c.peso limit 1;
  if t is null then select x into t from unnest(todos) x where x is distinct from anterior order by random() limit 1; end if;
  update gp_mm_rodadas set tema = t where id = r.id;
  update gp_mm_jogo set status = 'tema' where festa_id = f;
  return json_build_object('ok', true, 'tema', t);
end $$;

-- Batata-Quente
create or replace function equipe.gp_bq_estado(p_convidado uuid) returns json
language plpgsql security definer set search_path = public as $$
declare f uuid := gp__festa_de(p_convidado); j gp_bq_jogo; p gp_bq_participantes;
begin
  perform gp__bq_tick(f);
  select * into j from gp_bq_jogo where festa_id = f;
  select * into p from gp_bq_participantes where festa_id = f and geracao = j.geracao and convidado_id = p_convidado;
  return (gp__bq_comum(f)::jsonb || jsonb_build_object(
    'liberada', (select liberada from gp_brincadeiras where festa_id = f and id = 'batata-quente'),
    'participando', p.convidado_id is not null, 'eliminado', p.eliminado_rodada is not null, 'meu_motivo', p.motivo,
    'sou_portador', j.status = 'rodando' and j.portador = p_convidado))::json;
end $$;

create or replace function equipe.gp_bq_participar(p_convidado uuid) returns json
language plpgsql security definer set search_path = public as $$
declare f uuid := gp__festa_de(p_convidado); j gp_bq_jogo;
begin
  if f is null then return gp__err('Cadastro não encontrado. Faça o cadastro de novo.'); end if;
  select * into j from gp_bq_jogo where festa_id = f;
  if not (select liberada from gp_brincadeiras where festa_id = f and id = 'batata-quente') then return gp__err('Esta brincadeira ainda não foi liberada.'); end if;
  if j.status <> 'inscricao' then return gp__err('As inscrições já fecharam. Você entra na próxima partida!'); end if;
  insert into gp_bq_participantes(festa_id, geracao, convidado_id) values (f, j.geracao, p_convidado) on conflict do nothing;
  return json_build_object('ok', true);
end $$;

-- ============================================================ ANFITRIÕES
create or replace function equipe.gp_anf_entrar(p_festa text, p_login text, p_senha text) returns json
language plpgsql security definer set search_path = public, extensions as $$
declare f gp_festas; a gp_anfitrioes; tk text;
begin
  select * into f from gp_festas where codigo = lower(btrim(coalesce(p_festa,''))) for update;
  if f.id is null then return gp__err('Festa não encontrada. Confira o link.'); end if;
  if f.bloqueado_ate is not null and f.bloqueado_ate > now() then return gp__err('Muitas tentativas erradas. Espere 5 minutos.'); end if;
  select * into a from gp_anfitrioes where festa_id = f.id and login = lower(btrim(coalesce(p_login,''))) and ativo
    and crypt(coalesce(p_senha,''), senha_hash) = senha_hash;
  if a.id is null then
    if f.falhas + 1 >= 5 then update gp_festas set falhas = 0, bloqueado_ate = now() + interval '5 minutes' where id = f.id;
    else update gp_festas set falhas = f.falhas + 1 where id = f.id; end if;
    return gp__err('Login ou senha incorretos (depois de 5 erros, bloqueia por 5 minutos).');
  end if;
  update gp_festas set falhas = 0, bloqueado_ate = null where id = f.id;
  tk := encode(gen_random_bytes(32), 'hex');
  insert into gp_sessoes(token_hash, anfitriao_id, expira_em) values (encode(digest(tk, 'sha256'), 'hex'), a.id, now() + interval '30 days');
  return json_build_object('ok', true, 'token', tk, 'nome', a.nome);
end $$;

create or replace function equipe.gp_anf_sair(p_token text) returns json
language plpgsql security definer set search_path = public, extensions as $$
begin
  delete from gp_sessoes where token_hash = encode(digest(coalesce(p_token,''), 'sha256'), 'hex');
  return json_build_object('ok', true);
end $$;

create or replace function equipe.gp_admin_trocar_senha(p_token text, p_atual text, p_nova text) returns json
language plpgsql security definer set search_path = public, extensions as $$
declare a gp_anfitrioes := gp__anf(p_token);
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  if crypt(coalesce(p_atual,''), a.senha_hash) <> a.senha_hash then return gp__err('A senha atual não confere.'); end if;
  if char_length(coalesce(p_nova,'')) < 6 then return gp__err('A nova senha precisa ter pelo menos 6 caracteres.'); end if;
  update gp_anfitrioes set senha_hash = crypt(p_nova, gen_salt('bf')) where id = a.id;
  delete from gp_sessoes where anfitriao_id = a.id and token_hash <> encode(digest(p_token, 'sha256'), 'hex');
  return json_build_object('ok', true);
end $$;

create or replace function equipe.gp_admin_painel(p_token text) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token); f uuid := a.festa_id;
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  return (select json_build_object('ok', true, 'nome', a.nome, 'login', a.login,
    'festa', json_build_object('codigo', x.codigo, 'nome', x.nome, 'tipo', x.tipo, 'homenageado', x.homenageado, 'artigo', x.artigo, 'data', x.data, 'ativa', x.ativa),
    'anfitrioes', (select coalesce(json_agg(o.nome order by o.criado_em), '[]') from gp_anfitrioes o where o.festa_id = f and o.ativo),
    'palpites_abertos', x.palpites_abertos,
    'resultado', json_build_object('altura_mm', x.resultado_altura_mm, 'peso_g', x.resultado_peso_g),
    'brincadeiras', (select coalesce(json_agg(json_build_object('id', id, 'nome', nome, 'descricao', descricao, 'liberada', liberada or sempre, 'sempre', sempre) order by ordem), '[]') from gp_brincadeiras where festa_id = f),
    'convidados', (select coalesce(json_agg(json_build_object('id', c.id, 'nome', c.nome, 'sobrenome', c.sobrenome, 'telefone', c.telefone, 'criado_em', c.criado_em, 'altura_mm', p.altura_mm, 'peso_g', p.peso_g, 'palpite_em', p.criado_em) order by c.criado_em), '[]')
      from gp_convidados c left join gp_palpites p on p.convidado_id = c.id where c.festa_id = f and not c.teste))
    from gp_festas x where x.id = f);
end $$;

create or replace function equipe.gp_admin_brincadeira(p_token text, p_id text, p_liberada boolean) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token);
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  update gp_brincadeiras set liberada = p_liberada where festa_id = a.festa_id and id = p_id and not sempre;
  return json_build_object('ok', true);
end $$;

-- Anfitriões podem renomear cada brincadeira da festa (nome e descrição que os convidados veem)
create or replace function equipe.gp_admin_brincadeira_nome(p_token text, p_id text, p_nome text, p_descricao text) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token); n text := btrim(coalesce(p_nome,'')); d text := btrim(coalesce(p_descricao,''));
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  if char_length(n) < 2 or char_length(n) > 40 then return gp__err('O nome precisa ter de 2 a 40 caracteres.'); end if;
  if char_length(d) > 160 then return gp__err('A descrição pode ter até 160 caracteres.'); end if;
  update gp_brincadeiras set nome = n, descricao = d where festa_id = a.festa_id and id = p_id;
  if not found then return gp__err('Brincadeira não encontrada.'); end if;
  return json_build_object('ok', true);
end $$;

create or replace function equipe.gp_admin_excluir(p_token text, p_convidado uuid) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token);
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  delete from gp_convidados where id = p_convidado and festa_id = a.festa_id;
  return json_build_object('ok', true);
end $$;

create or replace function equipe.gp_admin_palpites(p_token text, p_abertos boolean) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token);
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  update gp_festas set palpites_abertos = p_abertos where id = a.festa_id;
  return json_build_object('ok', true);
end $$;

create or replace function equipe.gp_admin_resultado(p_token text, p_altura_mm integer, p_peso_g integer) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token);
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  update gp_festas set resultado_altura_mm = p_altura_mm, resultado_peso_g = p_peso_g where id = a.festa_id;
  return json_build_object('ok', true);
end $$;

create or replace function equipe.gp_admin_mensagens(p_token text) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token);
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  return json_build_object('ok', true, 'mensagens', (select coalesce(json_agg(json_build_object(
      'nome', c.nome || ' ' || c.sobrenome, 'para_homenageado', m.para_homenageado, 'para_anfitrioes', m.para_anfitrioes, 'atualizado_em', m.atualizado_em) order by m.criado_em desc), '[]')
    from gp_mensagens m join gp_convidados c on c.id = m.convidado_id where m.festa_id = a.festa_id));
end $$;

-- Palavra Secreta (anfitriões)
create or replace function equipe.gp_admin_ps(p_token text) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token); f uuid := a.festa_id;
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  return (select json_build_object('ok', true,
    'liberada', (select liberada from gp_brincadeiras where festa_id = f and id = 'palavra-secreta'),
    'status', j.status, 'rodada', j.rodada,
    'sorteios', (select coalesce(json_agg(json_build_object('ordem', s.ordem, 'palavra', s.palavra, 'nome', c.nome || ' ' || c.sobrenome) order by s.ordem), '[]')
        from gp_ps_sorteios s left join gp_ps_atribuicoes atr on atr.festa_id = f and atr.palavra = s.palavra left join gp_convidados c on c.id = atr.convidado_id where s.festa_id = f),
    'jogadores', (select coalesce(json_agg(json_build_object('nome', c.nome || ' ' || c.sobrenome, 'palavra', atr.palavra, 'sorteio', s.ordem) order by c.nome, c.sobrenome), '[]')
        from gp_ps_atribuicoes atr join gp_convidados c on c.id = atr.convidado_id left join gp_ps_sorteios s on s.festa_id = f and s.palavra = atr.palavra where atr.festa_id = f))
    from gp_ps_jogo j where j.festa_id = f);
end $$;

create or replace function equipe.gp_admin_ps_sortear(p_token text) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token); f uuid := a.festa_id; j gp_ps_jogo; w text; n int; quem text;
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  select * into j from gp_ps_jogo where festa_id = f for update;
  if j.status = 'fim' then return gp__err('O jogo já terminou. Recomece para jogar de novo.'); end if;
  select count(*) into n from gp_ps_atribuicoes atr where atr.festa_id = f and not exists(select 1 from gp_ps_sorteios s where s.festa_id = f and s.palavra = atr.palavra);
  if n < 2 then return gp__err('Precisa de pelo menos 2 pessoas com palavra para sortear.'); end if;
  select atr.palavra, c.nome || ' ' || c.sobrenome into w, quem
    from gp_ps_atribuicoes atr join gp_convidados c on c.id = atr.convidado_id
    where atr.festa_id = f and not exists(select 1 from gp_ps_sorteios s where s.festa_id = f and s.palavra = atr.palavra)
    order by random() limit 1;
  insert into gp_ps_sorteios(festa_id, ordem, palavra) values (f, (select coalesce(max(ordem),0) + 1 from gp_ps_sorteios where festa_id = f), w);
  update gp_ps_jogo set status = case when n - 1 <= 1 then 'fim' else 'em_jogo' end where festa_id = f;
  return json_build_object('ok', true, 'palavra', w, 'nome', quem, 'ativos', n - 1);
end $$;

create or replace function equipe.gp_admin_ps_recomecar(p_token text, p_embaralhar boolean) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token); f uuid := a.festa_id;
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  perform 1 from gp_ps_jogo where festa_id = f for update;
  delete from gp_ps_sorteios where festa_id = f;
  if p_embaralhar then
    create temp table if not exists _gp_jog(convidado_id uuid, rn bigint) on commit drop;
    delete from _gp_jog;
    insert into _gp_jog select convidado_id, row_number() over (order by random()) from gp_ps_atribuicoes where festa_id = f;
    delete from gp_ps_atribuicoes where festa_id = f;
    insert into gp_ps_atribuicoes(convidado_id, festa_id, palavra)
      select x.convidado_id, f, w.palavra from _gp_jog x
      join (select palavra, row_number() over (order by random()) rn from gp_ps_palavras where festa_id = f) w on w.rn = x.rn;
  end if;
  update gp_ps_jogo set status = 'aberto', rodada = rodada + 1 where festa_id = f;
  return json_build_object('ok', true);
end $$;

-- Show (anfitriões)
create or replace function equipe.gp_admin_sb(p_token text) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token); f uuid := a.festa_id; j gp_sb_jogo;
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  select * into j from gp_sb_jogo where festa_id = f;
  return json_build_object('ok', true,
    'liberada', (select liberada from gp_brincadeiras where festa_id = f and id = 'show-bebezao'),
    'status', j.status, 'atual', j.atual, 'revelada_ate', j.revelada_ate,
    'total', (select count(*) from gp_sb_perguntas where festa_id = f),
    'contagem', (select json_build_object('V', count(*) filter (where letra = 'V'), 'F', count(*) filter (where letra = 'F'))
       from gp_sb_respostas r join gp_convidados c on c.id = r.convidado_id where c.festa_id = f and r.ordem = j.atual),
    'ranking', (select coalesce(json_agg(json_build_object('nome', r.nome, 'acertos', r.acertos, 'sequencia', r.sequencia, 'primeiro_erro', r.primeiro_erro, 'respondidas', r.respondidas, 'posicao', r.posicao)), '[]') from gp__sb_ranking(f) r),
    'perguntas', (select coalesce(json_agg(json_build_object('ordem', ordem, 'texto', texto, 'correta', correta, 'explicacao', explicacao) order by ordem), '[]') from gp_sb_perguntas where festa_id = f));
end $$;

create or replace function equipe.gp_admin_sb_avancar(p_token text, p_acao text) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token); f uuid := a.festa_id; j gp_sb_jogo; tot int;
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  select * into j from gp_sb_jogo where festa_id = f for update;
  select count(*) into tot from gp_sb_perguntas where festa_id = f;
  if p_acao = 'soltar_pergunta' then
    if j.status not in ('aguardando','revelada') then return gp__err('Solte a resposta da pergunta atual primeiro.'); end if;
    if j.atual >= tot then return gp__err('Todas as perguntas já foram. Encerre o jogo.'); end if;
    update gp_sb_jogo set status = 'pergunta', atual = j.atual + 1 where festa_id = f;
  elsif p_acao = 'soltar_resposta' then
    if j.status <> 'pergunta' then return gp__err('Não há pergunta aberta.'); end if;
    update gp_sb_jogo set status = 'revelada', revelada_ate = j.atual where festa_id = f;
  elsif p_acao = 'encerrar' then
    if j.status = 'pergunta' then return gp__err('Solte a resposta antes de encerrar.'); end if;
    update gp_sb_jogo set status = 'fim' where festa_id = f;
  elsif p_acao = 'recomecar' then
    delete from gp_sb_respostas r using gp_convidados c where c.id = r.convidado_id and c.festa_id = f;
    update gp_sb_jogo set status = 'aguardando', atual = 0, revelada_ate = 0 where festa_id = f;
  else return gp__err('Ação desconhecida.');
  end if;
  return json_build_object('ok', true);
end $$;

-- p_ordem = total + 1 cria uma pergunta nova (até 30); texto vazio na última pergunta (ainda não solta) apaga ela.
create or replace function equipe.gp_admin_sb_editar(p_token text, p_ordem integer, p_texto text, p_correta text, p_explicacao text) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token); f uuid := a.festa_id; j gp_sb_jogo; tot int;
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  select * into j from gp_sb_jogo where festa_id = f;
  select count(*) into tot from gp_sb_perguntas where festa_id = f;
  if j.status <> 'aguardando' and p_ordem <= j.atual then return gp__err('Esta pergunta já foi solta e não pode mais ser editada.'); end if;
  if p_ordem < 1 or p_ordem > tot + 1 or p_ordem > 30 then return gp__err('Número de pergunta inválido (máximo 30).'); end if;
  if coalesce(btrim(p_texto),'') = '' then
    if p_ordem = tot and tot > 1 then delete from gp_sb_perguntas where festa_id = f and ordem = p_ordem; return json_build_object('ok', true, 'apagada', true); end if;
    return gp__err('Escreva a afirmação.');
  end if;
  if p_correta not in ('V','F') then return gp__err('Escolha a resposta certa.'); end if;
  insert into gp_sb_perguntas(festa_id, ordem, texto, correta, explicacao) values (f, p_ordem, left(btrim(p_texto),300), p_correta, left(btrim(coalesce(p_explicacao,'')),300))
    on conflict (festa_id, ordem) do update set texto = excluded.texto, correta = excluded.correta, explicacao = excluded.explicacao;
  return json_build_object('ok', true);
end $$;

-- Mímica (anfitriões)
create or replace function equipe.gp_admin_mm(p_token text) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token); f uuid := a.festa_id; j gp_mm_jogo; w text;
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  select * into j from gp_mm_jogo where festa_id = f;
  select p.palavra into w from gp_mm_lances l join gp_mm_palavras p on p.id = l.palavra_id
    where l.rodada_id = j.rodada_atual and l.resultado is null order by l.id desc limit 1;
  return (gp__mm_comum(f)::jsonb || jsonb_build_object('ok', true,
    'liberada', (select liberada from gp_brincadeiras where festa_id = f and id = 'jogo-mimica'),
    'permite_repetidas', j.permite_repetidas,
    'palavra', case when j.status = 'jogando' then w end,
    'tem_rodadas', exists(select 1 from gp_mm_rodadas where festa_id = f and geracao = j.geracao and not cancelada),
    'duplas', (select coalesce(json_agg(json_build_object('id', d.id, 'ordem', d.ordem,
        'membros', json_build_array(json_build_object('id', c1.id, 'nome', c1.nome || ' ' || c1.sobrenome), json_build_object('id', c2.id, 'nome', c2.nome || ' ' || c2.sobrenome))) order by d.ordem), '[]')
      from gp_mm_duplas d join gp_convidados c1 on c1.id = d.membro1 join gp_convidados c2 on c2.id = d.membro2 where d.festa_id = f and d.ativa),
    'convidados', (select coalesce(json_agg(json_build_object('id', id, 'nome', nome || ' ' || sobrenome) order by nome, sobrenome), '[]') from gp_convidados where festa_id = f and not teste),
    'lances', (select coalesce(json_agg(json_build_object('palavra', p.palavra, 'resultado', l.resultado) order by l.id), '[]')
      from gp_mm_lances l join gp_mm_palavras p on p.id = l.palavra_id where l.rodada_id = j.rodada_atual and l.resultado is not null)))::json;
end $$;

create or replace function equipe.gp_admin_mm_duplas(p_token text, p_duplas json) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token); f uuid := a.festa_id; n int; ids uuid[]; d json; i int := 0; teste boolean;
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  select permite_repetidas into teste from gp_mm_jogo where festa_id = f;
  if (select status from gp_mm_jogo where festa_id = f) <> 'config' then return gp__err('Só dá para mudar as duplas antes de começar o jogo.'); end if;
  n := json_array_length(p_duplas);
  if n < 4 or n > 8 then return gp__err('Monte de 4 a 8 duplas.'); end if;
  select array_agg(nullif(x,'')::uuid) into ids from (select json_array_elements_text(e) x from json_array_elements(p_duplas) e) s;
  if coalesce(array_length(ids, 1),0) <> n * 2 or exists(select 1 from unnest(ids) u where u is null) then return gp__err('Escolha as duas pessoas de cada dupla.'); end if;
  if not teste and (select count(distinct u) from unnest(ids) u) <> n * 2 then return gp__err('Uma mesma pessoa está em mais de uma dupla (ou duas vezes na mesma). Para testar, ligue o modo teste.'); end if;
  if (select count(*) from gp_convidados where festa_id = f and id = any(ids)) <> (select count(distinct u) from unnest(ids) u) then return gp__err('Alguma pessoa escolhida não está mais cadastrada.'); end if;
  update gp_mm_duplas set ativa = false where festa_id = f and ativa;
  for d in select * from json_array_elements(p_duplas) loop
    i := i + 1;
    insert into gp_mm_duplas(festa_id, ordem, membro1, membro2) values (f, i, (d->>0)::uuid, (d->>1)::uuid);
  end loop;
  return json_build_object('ok', true);
end $$;

create or replace function equipe.gp_admin_mm_teste(p_token text, p_permite boolean) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token);
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  update gp_mm_jogo set permite_repetidas = coalesce(p_permite, false) where festa_id = a.festa_id;
  return json_build_object('ok', true);
end $$;

create or replace function equipe.gp_admin_mm_acao(p_token text, p_acao text, p_dupla integer default null, p_mimico uuid default null) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token); f uuid := a.festa_id; j gp_mm_jogo; r gp_mm_rodadas; rid int; n int;
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  select * into j from gp_mm_jogo where festa_id = f for update;
  select * into r from gp_mm_rodadas where id = j.rodada_atual;
  if p_acao = 'comecar' then
    if j.status <> 'config' then return gp__err('O jogo já começou.'); end if;
    select count(*) into n from gp_mm_duplas where festa_id = f and ativa;
    if n < 4 or n > 8 then return gp__err('Salve de 4 a 8 duplas antes de começar.'); end if;
    update gp_mm_jogo set status = 'pronto', rodada_atual = null where festa_id = f;
  elsif p_acao = 'editar_duplas' then
    if j.status <> 'pronto' or exists(select 1 from gp_mm_rodadas where festa_id = f and geracao = j.geracao and not cancelada) then
      return gp__err('Depois que alguma dupla jogou, só dá para mudar as duplas recomeçando o jogo.'); end if;
    update gp_mm_jogo set status = 'config' where festa_id = f;
  elsif p_acao = 'chamar' then
    if j.status <> 'pronto' then return gp__err('Termine a rodada atual antes de chamar outra dupla.'); end if;
    if not exists(select 1 from gp_mm_duplas d where d.festa_id = f and d.ativa and d.id = p_dupla and p_mimico in (d.membro1, d.membro2)) then
      return gp__err('Escolha quem da dupla vai fazer a mímica.'); end if;
    insert into gp_mm_rodadas(festa_id, dupla_id, mimico_id, geracao) values (f, p_dupla, p_mimico, j.geracao) returning id into rid;
    update gp_mm_jogo set status = 'roleta', rodada_atual = rid where festa_id = f;
  elsif p_acao = 'cancelar' then
    if j.status not in ('roleta','tema') then return gp__err('Não há rodada para cancelar.'); end if;
    update gp_mm_rodadas set cancelada = true where id = r.id;
    update gp_mm_jogo set status = 'pronto', rodada_atual = null where festa_id = f;
  elsif p_acao = 'iniciar' then
    if j.status <> 'tema' then return gp__err('Espere a roleta ser girada.'); end if;
    update gp_mm_rodadas set fim_em = clock_timestamp() + interval '60 seconds' where id = r.id;
    perform gp__mm_sortear(r.id);
    update gp_mm_jogo set status = 'jogando' where festa_id = f;
  elsif p_acao in ('acertou','pulou') then
    if j.status <> 'jogando' then return gp__err('Não há rodada em andamento.'); end if;
    if clock_timestamp() >= r.fim_em then return gp__err('O tempo acabou!'); end if;
    update gp_mm_lances set resultado = p_acao where id = (select id from gp_mm_lances where rodada_id = r.id and resultado is null order by id desc limit 1);
    perform gp__mm_sortear(r.id);
  elsif p_acao = 'parar' then
    if j.status <> 'jogando' then return gp__err('Não há rodada em andamento.'); end if;
    update gp_mm_rodadas set fim_em = least(fim_em, clock_timestamp()) where id = r.id;
  elsif p_acao = 'proxima' then
    if j.status <> 'jogando' or clock_timestamp() < r.fim_em then return gp__err('Espere o tempo acabar.'); end if;
    update gp_mm_jogo set status = 'pronto', rodada_atual = null where festa_id = f;
  elsif p_acao = 'encerrar' then
    if j.status <> 'pronto' then return gp__err('Termine a rodada atual antes de encerrar.'); end if;
    update gp_mm_jogo set status = 'fim' where festa_id = f;
  elsif p_acao = 'reabrir' then
    if j.status <> 'fim' then return gp__err('O jogo não está encerrado.'); end if;
    update gp_mm_jogo set status = 'pronto' where festa_id = f;
  elsif p_acao = 'recomecar' then
    update gp_mm_jogo set status = 'config', rodada_atual = null, geracao = j.geracao + 1 where festa_id = f;
  else return gp__err('Ação desconhecida.');
  end if;
  return json_build_object('ok', true);
end $$;

-- Batata-Quente (anfitriões)
create or replace function equipe.gp_admin_bq(p_token text) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token); f uuid := a.festa_id; j gp_bq_jogo;
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  perform gp__bq_tick(f);
  select * into j from gp_bq_jogo where festa_id = f;
  return (gp__bq_comum(f)::jsonb || jsonb_build_object('ok', true, 'teste', j.teste, 'duracao', j.duracao,
    'liberada', (select liberada from gp_brincadeiras where festa_id = f and id = 'batata-quente'),
    'lista', (select coalesce(json_agg(json_build_object('nome', c.nome || ' ' || c.sobrenome, 'eliminado_rodada', p.eliminado_rodada, 'motivo', p.motivo, 'prenda', p.prenda)
        order by p.eliminado_rodada nulls first, p.eliminado_em, c.nome), '[]')
      from gp_bq_participantes p join gp_convidados c on c.id = p.convidado_id where p.festa_id = f and p.geracao = j.geracao)))::json;
end $$;

create or replace function equipe.gp_admin_bq_acao(p_token text, p_acao text) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token); f uuid := a.festa_id; j gp_bq_jogo; n int; ptxt text;
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  perform gp__bq_tick(f);
  select * into j from gp_bq_jogo where festa_id = f for update;
  if p_acao = 'rodada' then
    if j.status not in ('inscricao','aguardando','explodiu') then return gp__err('Termine a rodada atual primeiro.'); end if;
    select count(*) into n from gp_bq_participantes where festa_id = f and geracao = j.geracao and eliminado_rodada is null;
    if n < 2 then return gp__err('Precisa de pelo menos 2 participantes.'); end if;
    update gp_bq_jogo set status = 'rodando', rodada = j.rodada + 1, inicio = clock_timestamp(),
      fim_em = clock_timestamp() + j.duracao * interval '1 second', passes = -1, perdedor = null where festa_id = f;
    perform gp__bq_entregar(f, null);
  elsif p_acao = 'cumpriu' then
    if j.status <> 'rodando' then return gp__err('A batata não está com ninguém agora.'); end if;
    perform gp__bq_entregar(f, j.portador);
  elsif p_acao = 'nao_cumpriu' then
    if j.status <> 'rodando' then return gp__err('A batata não está com ninguém agora.'); end if;
    select texto into ptxt from gp_bq_prendas where id = j.prenda_id;
    n := gp__bq_eliminar(f, j.portador, 'prenda', ptxt);
    if n <= 1 then update gp_bq_jogo set status = 'fim', portador = null, prenda_id = null, perdedor = null where festa_id = f;
    else perform gp__bq_entregar(f, j.portador); end if;
  elsif p_acao = 'recomecar' then
    update gp_bq_jogo set status = 'inscricao', geracao = j.geracao + 1, rodada = 0, portador = null, inicio = null, fim_em = null,
      passes = 0, perdedor = null, prenda_id = null where festa_id = f;
    if j.teste then insert into gp_bq_participantes(festa_id, geracao, convidado_id) select f, j.geracao + 1, id from gp_convidados where festa_id = f and teste on conflict do nothing; end if;
  else return gp__err('Ação desconhecida.');
  end if;
  return json_build_object('ok', true);
end $$;

create or replace function equipe.gp_admin_bq_teste(p_token text, p_ligar boolean) returns json
language plpgsql security definer set search_path = public as $$
declare a gp_anfitrioes := gp__anf(p_token); f uuid := a.festa_id; j gp_bq_jogo;
begin
  if a.id is null then return gp__err('Sessão expirada. Entre de novo.'); end if;
  select * into j from gp_bq_jogo where festa_id = f for update;
  if j.status = 'rodando' then return gp__err('Espere a rodada atual terminar.'); end if;
  update gp_bq_jogo set teste = p_ligar, duracao = 90, status = 'inscricao', geracao = j.geracao + 1, rodada = 0, portador = null,
    inicio = null, fim_em = null, passes = 0, perdedor = null, prenda_id = null where festa_id = f;
  if p_ligar then insert into gp_bq_participantes(festa_id, geracao, convidado_id) select f, j.geracao + 1, id from gp_convidados where festa_id = f and teste on conflict do nothing; end if;
  return json_build_object('ok', true);
end $$;

-- ============================================================ PERMISSÕES
do $$ declare r record; begin
  for r in select n.nspname, p.proname, pg_get_function_identity_arguments(p.oid) args
           from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where (n.nspname = 'public' and p.proname like 'gp\_\_%') or (n.nspname = 'equipe' and p.proname like 'gp\_%') loop
    execute format('revoke all on function %I.%I(%s) from public, anon, authenticated', r.nspname, r.proname, r.args);
    if r.nspname = 'equipe' then
      execute format('grant execute on function %I.%I(%s) to %s', r.nspname, r.proname, r.args,
        case when r.proname like 'gp\_equipe\_%' then 'authenticated' else 'anon, authenticated' end);
    end if;
  end loop;
end $$;

notify pgrst, 'reload schema';
