-- BK Game Party: fotos da página do produto, trocadas pela equipe BK no Designer (painel #equipe).
-- As imagens ficam no bucket público equipe-site, pasta gameparty/; esta tabela guarda qual foto vale para cada lugar.
-- url vazia (null) = a página usa a imagem padrão que está no repositório.

create table if not exists public.gp_pagina_fotos (
  chave text primary key check (chave ~ '^[a-z0-9-]{2,40}$'),
  url text check (url ~ '^https://'),
  atualizado_em timestamptz not null default now()
);
alter table public.gp_pagina_fotos enable row level security;
revoke all on public.gp_pagina_fotos from anon, authenticated;

-- Leitura pública: mapa chave -> url só das fotos trocadas.
create or replace function equipe.gp_pagina_fotos()
returns jsonb language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_object_agg(chave, url), '{}'::jsonb) from public.gp_pagina_fotos where url is not null
$$;

-- Equipe BK: grava a foto de um lugar da página; p_url vazia volta para a imagem padrão.
create or replace function equipe.gp_equipe_foto(p_chave text, p_url text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare v_url text := nullif(trim(coalesce(p_url, '')), '');
begin
  if not public.gp__equipe_ok() then return jsonb_build_object('ok', false, 'erro', 'Acesso só para a equipe BK.'); end if;
  if p_chave is null or p_chave !~ '^[a-z0-9-]{2,40}$' then return jsonb_build_object('ok', false, 'erro', 'Lugar inválido.'); end if;
  if v_url is not null and v_url !~ '^https://nmrxdymgxqlgrgeizgso\.supabase\.co/storage/v1/object/public/equipe-site/gameparty/' then
    return jsonb_build_object('ok', false, 'erro', 'Envie a foto pelo próprio painel.');
  end if;
  insert into public.gp_pagina_fotos (chave, url, atualizado_em) values (p_chave, v_url, now())
  on conflict (chave) do update set url = excluded.url, atualizado_em = now();
  return jsonb_build_object('ok', true);
end $$;

revoke all on function equipe.gp_pagina_fotos() from public;
revoke all on function equipe.gp_equipe_foto(text, text) from public;
grant execute on function equipe.gp_pagina_fotos() to anon, authenticated;
grant execute on function equipe.gp_equipe_foto(text, text) to authenticated;

-- Envio das fotos: só quem tem o módulo BK na Área da Equipe, só na pasta gameparty/.
create policy gameparty_fotos_enviar on storage.objects for insert to authenticated
  with check (bucket_id = 'equipe-site' and (storage.foldername(name))[1] = 'gameparty' and equipe.pode('modulos', 'bk'));

notify pgrst, 'reload schema';
