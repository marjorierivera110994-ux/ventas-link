-- Se quitan las invitaciones con 30 días gratis: nadie puede canjear un código ni consultar el suyo.
revoke execute on function public.canjear_invitacion(text) from authenticated;
revoke execute on function public.mi_invitacion() from authenticated;
