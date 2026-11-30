# Base de datos — DespachoRC

Sistema de gestión para despachos contables. Permite que múltiples despachos (organizaciones) manejen sus clientes, contadores, cotizaciones, actividades, documentos y conversaciones desde una sola base.

---

## Archivos en esta carpeta

| Archivo | Qué hace |
|---|---|
| `01_tablas.sql` | Crea todas las tablas (catálogos y principales) |
| `02_rls.sql` | Seguridad por filas: quién puede ver qué, y las funciones auxiliares |
| `03_trigger.sql` | Automatización: al aceptar una cotización se crea la actividad |
| `04_seed.sql` | Datos iniciales: roles, estatus, catálogos, organizaciones de prueba |

Orden de ejecución obligatorio: `01 → 02 → 03 → 04`

---

## Roles del sistema

| Rol | Descripción |
|---|---|
| `owner` | Dueño del sistema. Ve y controla absolutamente todo, sin restricción de organización |
| `admin` | Administrador de un despacho. Gestiona contadores y clientes de su organización |
| `contador` | Ve solo a sus clientes asignados y las actividades que le corresponden |
| `cliente` | Ve solo su propia información: cotizaciones, actividades, documentos y conversaciones |

---

## Estructura general

### Tablas de catálogo
Son datos fijos de solo lectura. Cualquier usuario autenticado puede leerlas. No tienen RLS activo.

| Tabla | Contenido |
|---|---|
| `roles` | owner, admin, contador, cliente |
| `estatus_usuarios` | activo, inactivo |
| `estatus_cotizacion` | pendiente, aceptada, rechazada, cancelada |
| `estatus_actividad` | pendiente, en_proceso, completada, cancelada |
| `regimenes_fiscales` | Catálogo oficial del SAT (14 regímenes) |
| `especialidad_contador` | Especialidades que puede tener un contador |
| `categorias` | Fiscal, Laboral, Contable, Constitución y trámites, Facturación |
| `catalogo_actividades` | 25 tipos de servicios concretos |
| `lista_actividades` | Relaciona categorías con actividades (tabla intermedia) |
| `categoria_documentos` | Tipos de documentos que se pueden subir |

### Tablas principales
Tienen RLS activo. Cada fila solo es visible para quien tiene permiso.

| Tabla | Descripción |
|---|---|
| `organizaciones` | Cada despacho es una organización |
| `usuarios` | Todos los usuarios del sistema (vinculados a `auth.users`) |
| `cotizaciones` | Solicitudes de servicio que hace un cliente |
| `actividades` | Trabajos en curso, creados automáticamente al aceptar una cotización |
| `carpetas` | Carpetas de documentos por cliente |
| `documentos` | Archivos subidos, ligados a una carpeta o actividad |
| `conversaciones` | Hilos de chat entre contador-cliente o admin-cliente |
| `mensajes` | Mensajes dentro de una conversación |

---

## Flujo principal

```
1. El cliente crea una cotización
         ↓
2. El admin la revisa y cambia el estatus a "aceptada"
         ↓
3. El trigger crea automáticamente una Actividad
   asignada al contador que tiene ese cliente
         ↓
4. El contador trabaja en la Actividad y puede subir Documentos
         ↓
5. Todo queda registrado con historial
```

El paso 3 es automático. No se necesita crear la actividad desde el código.

---

## Seguridad (RLS)

### Funciones auxiliares disponibles

```sql
get_my_org_id()                          -- UUID de la organización del usuario actual
get_my_role()                            -- rol del usuario actual en minúsculas
is_contador_de(cliente_id uuid)          -- true si ese cliente es del contador actual
is_participante_conversacion(conv_id)    -- true si el usuario está en esa conversación
```

### Resumen de políticas por tabla

**organizaciones**
- `owner` → todo
- `admin` → ver y actualizar la suya
- `contador` / `cliente` → solo ver la suya

**usuarios**
- `owner` → todo
- `admin` → gestionar contadores y clientes de su organización
- `contador` → ver sus clientes asignados
- `cliente` → ver a su contador asignado
- Todos → ver y editar su propio perfil

**cotizaciones**
- `owner` → todo
- `admin` → todo en su organización
- `contador` → solo ver las de sus clientes
- `cliente` → ver, crear y editar las suyas

**actividades**
- `owner` → todo
- `admin` → todo en su organización
- `contador` → ver y actualizar las suyas
- `cliente` → solo ver las suyas

**documentos**
- `owner` → todo
- `admin` → todo en su organización
- `contador` → ver y subir en sus actividades
- `cliente` → ver y subir los suyos

**carpetas**
- `owner` → todo
- `admin` → todo en su organización
- `contador` → ver las de sus clientes
- `cliente` → ver y crear las suyas

**conversaciones**
- `owner` → todo
- `admin` → todo en hilos `cliente_admin` de su organización
- `contador` → ver y crear hilos `contador_cliente` donde participa
- `cliente` → ver y crear hilos donde participa

**mensajes**
- `owner` → todo
- Participante de la conversación → ver y enviar

---

## Conexión desde Next.js

### Instalación

```bash
npm install @supabase/supabase-js
```

### Variables de entorno (`.env.local`)

```env
NEXT_PUBLIC_SUPABASE_URL=https://tu-proyecto.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=tu-anon-key
```

### Cliente (`lib/supabase.ts`)

```ts
import { createClient } from '@supabase/supabase-js'

export const supabase = createClient(
  process.env.NEXT_PUBLIC_SUPABASE_URL!,
  process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!
)
```

### Ejemplos de uso

```ts
// Login
await supabase.auth.signInWithPassword({ email, password })

// Leer cotizaciones (el RLS filtra automáticamente según el rol)
const { data } = await supabase.from('cotizaciones').select('*')

// Crear cotización
await supabase.from('cotizaciones').insert({
  titulo: 'Declaración anual',
  organizacion_id: '...',
  cliente_id: user.id
})

// Actualizar estatus (si el admin pone "aceptada", el trigger crea la actividad)
await supabase.from('cotizaciones')
  .update({ estatus_id: '...' })
  .eq('id', cotizacionId)

// Escuchar mensajes nuevos en tiempo real
supabase.channel('mensajes')
  .on('postgres_changes', {
    event: 'INSERT',
    schema: 'public',
    table: 'mensajes',
    filter: `conversacion_id=eq.${id}`
  }, (payload) => console.log(payload.new))
  .subscribe()
```
