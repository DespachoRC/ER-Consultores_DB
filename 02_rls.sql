alter table roles                 disable row level security;
alter table estatus_usuarios      disable row level security;
alter table estatus_cotizacion    disable row level security;
alter table estatus_actividad     disable row level security;
alter table regimenes_fiscales    disable row level security;
alter table especialidad_contador disable row level security;
alter table categorias            disable row level security;
alter table catalogo_actividades  disable row level security;
alter table lista_actividades     disable row level security;
alter table categoria_documentos  disable row level security;

grant select on
    roles,
    estatus_usuarios,
    estatus_cotizacion,
    estatus_actividad,
    regimenes_fiscales,
    especialidad_contador,
    categorias,
    catalogo_actividades,
    lista_actividades,
    categoria_documentos
to authenticated;

alter table organizaciones enable row level security;
alter table usuarios       enable row level security;
alter table cotizaciones   enable row level security;
alter table actividades    enable row level security;
alter table carpetas       enable row level security;
alter table documentos     enable row level security;
alter table conversaciones enable row level security;
alter table mensajes       enable row level security;

grant select, insert, update, delete on
    organizaciones,
    usuarios,
    cotizaciones,
    actividades,
    carpetas,
    documentos,
    conversaciones,
    mensajes
to authenticated;


create or replace function get_my_org_id()
returns uuid as $$
    select organizacion_id from usuarios where id = auth.uid();
$$ language sql stable security definer set search_path = public;

create or replace function get_my_role()
returns text as $$
    select lower(r.nombre)
    from roles r
    where r.id = (select rol_id from usuarios where id = auth.uid());
$$ language sql stable security definer set search_path = public;

create or replace function is_contador_de(p_cliente_id uuid)
returns boolean as $$
    select exists (
        select 1 from usuarios
        where id = p_cliente_id and contador_id = auth.uid()
    );
$$ language sql stable security definer set search_path = public;

create or replace function is_participante_conversacion(p_conversacion_id uuid)
returns boolean as $$
    select exists (
        select 1 from conversaciones
        where id = p_conversacion_id
        and (cliente_id = auth.uid() or contador_id = auth.uid() or admin_id = auth.uid())
    );
$$ language sql stable security definer set search_path = public;


-- organizaciones
create policy "owner: todas las organizaciones"
on organizaciones for all
using (get_my_role() = 'owner')
with check (get_my_role() = 'owner');

create policy "admin: ver su organizacion"
on organizaciones for select
using (get_my_role() = 'admin' and id = get_my_org_id());

create policy "admin: actualizar su organizacion"
on organizaciones for update
using (get_my_role() = 'admin' and id = get_my_org_id())
with check (id = get_my_org_id());

create policy "contador: ver su organizacion"
on organizaciones for select
using (get_my_role() = 'contador' and id = get_my_org_id());

create policy "cliente: ver su organizacion"
on organizaciones for select
using (get_my_role() = 'cliente' and id = get_my_org_id());


-- usuarios
create policy "owner: control total usuarios"
on usuarios for all
using (get_my_role() = 'owner')
with check (get_my_role() = 'owner');

create policy "admin: gestionar contadores y clientes de su org"
on usuarios for all
using (
    get_my_role() = 'admin'
    and organizacion_id = get_my_org_id()
    and rol_id in (select id from roles where nombre in ('contador', 'cliente'))
)
with check (
    organizacion_id = get_my_org_id()
    and rol_id in (select id from roles where nombre in ('contador', 'cliente'))
);

create policy "todos: ver mi propio perfil"
on usuarios for select
using (id = auth.uid());

create policy "todos: actualizar mi propio perfil"
on usuarios for update
using (id = auth.uid())
with check (id = auth.uid());

create policy "contador: ver sus clientes asignados"
on usuarios for select
using (get_my_role() = 'contador' and contador_id = auth.uid());

create policy "cliente: ver a su contador asignado"
on usuarios for select
using (
    get_my_role() = 'cliente'
    and id = (select contador_id from usuarios where id = auth.uid())
);


-- cotizaciones
create policy "owner: control total cotizaciones"
on cotizaciones for all
using (get_my_role() = 'owner')
with check (get_my_role() = 'owner');

create policy "admin: gestionar cotizaciones de su org"
on cotizaciones for all
using (get_my_role() = 'admin' and organizacion_id = get_my_org_id())
with check (organizacion_id = get_my_org_id());

create policy "contador: ver cotizaciones de sus clientes"
on cotizaciones for select
using (get_my_role() = 'contador' and is_contador_de(cliente_id));

create policy "cliente: ver mis cotizaciones"
on cotizaciones for select
using (get_my_role() = 'cliente' and cliente_id = auth.uid());

create policy "cliente: crear cotizaciones"
on cotizaciones for insert
with check (
    get_my_role() = 'cliente'
    and cliente_id = auth.uid()
    and organizacion_id = get_my_org_id()
);

create policy "cliente: editar mis cotizaciones"
on cotizaciones for update
using (get_my_role() = 'cliente' and cliente_id = auth.uid())
with check (cliente_id = auth.uid());


-- actividades
create policy "owner: control total actividades"
on actividades for all
using (get_my_role() = 'owner')
with check (get_my_role() = 'owner');

create policy "admin: gestionar actividades de su org"
on actividades for all
using (get_my_role() = 'admin' and organizacion_id = get_my_org_id())
with check (get_my_role() = 'admin' and organizacion_id = get_my_org_id());

create policy "contador: ver sus actividades asignadas"
on actividades for select
using (get_my_role() = 'contador' and contador_id = auth.uid());

create policy "contador: actualizar sus actividades asignadas"
on actividades for update
using (get_my_role() = 'contador' and contador_id = auth.uid())
with check (contador_id = auth.uid());

create policy "cliente: ver sus actividades"
on actividades for select
using (get_my_role() = 'cliente' and cliente_id = auth.uid());


-- documentos
create policy "owner: control total documentos"
on documentos for all
using (get_my_role() = 'owner')
with check (get_my_role() = 'owner');

create policy "admin: gestionar documentos de su org"
on documentos for all
using (get_my_role() = 'admin' and organizacion_id = get_my_org_id())
with check (organizacion_id = get_my_org_id());

create policy "contador: ver documentos de sus actividades"
on documentos for select
using (
    get_my_role() = 'contador'
    and actividad_id in (select id from actividades where contador_id = auth.uid())
);

create policy "contador: subir documentos a sus actividades"
on documentos for insert
with check (
    get_my_role() = 'contador'
    and subido_por_id = auth.uid()
    and organizacion_id = get_my_org_id()
    and carpeta_id is null
    and actividad_id in (select id from actividades where contador_id = auth.uid())
    and cliente_id = (select cliente_id from actividades where id = actividad_id)
);

create policy "cliente: ver mis documentos"
on documentos for select
using (get_my_role() = 'cliente' and cliente_id = auth.uid());

create policy "cliente: subir mis documentos"
on documentos for insert
with check (
    get_my_role() = 'cliente'
    and cliente_id = auth.uid()
    and subido_por_id = auth.uid()
    and organizacion_id = get_my_org_id()
);


-- carpetas
create policy "owner: control total carpetas"
on carpetas for all
using (get_my_role() = 'owner')
with check (get_my_role() = 'owner');

create policy "admin: gestionar carpetas de su org"
on carpetas for all
using (get_my_role() = 'admin' and organizacion_id = get_my_org_id())
with check (organizacion_id = get_my_org_id());

create policy "contador: ver carpetas de sus clientes"
on carpetas for select
using (get_my_role() = 'contador' and is_contador_de(cliente_id));

create policy "cliente: ver mis carpetas"
on carpetas for select
using (get_my_role() = 'cliente' and cliente_id = auth.uid());

create policy "cliente: crear mis carpetas"
on carpetas for insert
with check (
    get_my_role() = 'cliente'
    and cliente_id = auth.uid()
    and organizacion_id = get_my_org_id()
);


-- conversaciones
create policy "owner: control total conversaciones"
on conversaciones for all
using (get_my_role() = 'owner')
with check (get_my_role() = 'owner');

create policy "admin: hilos cliente-admin de su org"
on conversaciones for all
using (get_my_role() = 'admin' and tipo = 'cliente_admin' and organizacion_id = get_my_org_id())
with check (tipo = 'cliente_admin' and organizacion_id = get_my_org_id());

create policy "contador: hilos donde participa"
on conversaciones for select
using (get_my_role() = 'contador' and contador_id = auth.uid());

create policy "contador: crear hilos con sus clientes"
on conversaciones for insert
with check (
    get_my_role() = 'contador'
    and contador_id = auth.uid()
    and tipo = 'contador_cliente'
);

create policy "cliente: hilos donde participa"
on conversaciones for select
using (get_my_role() = 'cliente' and cliente_id = auth.uid());

create policy "cliente: crear hilos"
on conversaciones for insert
with check (get_my_role() = 'cliente' and cliente_id = auth.uid());


-- mensajes
create policy "owner: control total mensajes"
on mensajes for all
using (get_my_role() = 'owner')
with check (get_my_role() = 'owner');

create policy "participante: ver mensajes de mis conversaciones"
on mensajes for select
using (is_participante_conversacion(conversacion_id));

create policy "participante: enviar mensajes en mis conversaciones"
on mensajes for insert
with check (
    is_participante_conversacion(conversacion_id)
    and remitente_id = auth.uid()
);
