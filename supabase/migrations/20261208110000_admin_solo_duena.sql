-- Corrección de seguridad: las funciones admin_* no revisaban si quien las llama es la administradora.
-- Cualquier cuenta con sesión podía leer costos, vendedoras y bitácora, o cambiar la comisión.
-- Esta migración agrega al inicio de cada una la revisión public.soy_admin() y quita el acceso anónimo.
-- Si el cuerpo de una función no se encuentra, la migración se detiene sin cambiar nada.

do $$
declare
  r record;
  d text;
  i int;
  marca text := E'\nbegin\n';
begin
  for r in
    select p.oid::regprocedure as firma, pg_get_functiondef(p.oid) as def
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.proname like 'admin\_%' and p.prosecdef
  loop
    d := r.def;
    if position('NO_ADMIN' in d) = 0 then
      i := position(marca in d);
      if i = 0 then
        raise exception 'No se encontró el inicio del cuerpo en %', r.firma;
      end if;
      d := substr(d, 1, i - 1 + length(marca))
        || '  if not public.soy_admin() then raise exception ''NO_ADMIN'' using errcode = ''P0001''; end if;' || E'\n'
        || substr(d, i + length(marca));
      execute d;
    end if;
    execute format('revoke all on function %s from public, anon', r.firma);
    execute format('grant execute on function %s to authenticated', r.firma);
  end loop;
end $$;
