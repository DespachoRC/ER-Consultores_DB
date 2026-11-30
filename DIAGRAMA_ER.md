# Diagrama ER — DespachoRC

```mermaid
erDiagram

    %% ─────────────────────────────────────────
    %% CATÁLOGOS (solo lectura)
    %% ─────────────────────────────────────────

    roles {
        uuid id PK
        varchar nombre
    }

    estatus_usuarios {
        uuid id PK
        varchar nombre
    }

    estatus_cotizacion {
        uuid id PK
        varchar nombre
    }

    estatus_actividad {
        uuid id PK
        varchar nombre
    }

    regimenes_fiscales {
        uuid id PK
        varchar nombre
        boolean activo
    }

    especialidad_contador {
        uuid id PK
        varchar nombre
        boolean activo
    }

    categorias {
        uuid id PK
        varchar nombre
    }

    catalogo_actividades {
        uuid id PK
        varchar nombre
        boolean activo
    }

    lista_actividades {
        uuid id PK
        uuid categoria_id FK
        uuid catalogo_actividad_id FK
    }

    categoria_documentos {
        uuid id PK
        varchar nombre
        boolean activo
    }


    %% ─────────────────────────────────────────
    %% TABLAS PRINCIPALES
    %% ─────────────────────────────────────────

    organizaciones {
        uuid id PK
        varchar nombre
    }

    usuarios {
        uuid id PK
        varchar nombre
        varchar apellido_paterno
        varchar email
        varchar rfc
        uuid estatus_id FK
        uuid regimen_fiscal_id FK
        uuid rol_id FK
        uuid contador_id FK
        uuid organizacion_id FK
        timestamp fecha_creacion
    }

    cotizaciones {
        uuid id PK
        uuid organizacion_id FK
        varchar titulo
        text descripcion
        numeric precio
        uuid cliente_id FK
        uuid estatus_id FK
        uuid actividad_catalogo_id FK
        timestamp fecha_creacion
    }

    actividades {
        uuid id PK
        uuid organizacion_id FK
        uuid cotizacion_id FK
        uuid cliente_id FK
        uuid contador_id FK
        varchar titulo
        text descripcion
        numeric precio
        uuid estatus_id FK
        timestamp fecha_creacion
    }

    carpetas {
        uuid id PK
        uuid organizacion_id FK
        uuid cliente_id FK
        varchar nombre
        timestamp fecha_creacion
    }

    documentos {
        uuid id PK
        uuid organizacion_id FK
        uuid cliente_id FK
        uuid subido_por_id FK
        uuid carpeta_id FK
        uuid actividad_id FK
        uuid categoria_id FK
        varchar nombre_archivo
        text ruta_archivo
        timestamp fecha_creacion
    }

    conversaciones {
        uuid id PK
        uuid organizacion_id FK
        varchar tipo
        uuid cliente_id FK
        uuid contador_id FK
        uuid admin_id FK
        uuid cotizacion_id FK
        uuid actividad_id FK
        timestamp fecha_creacion
    }

    mensajes {
        uuid id PK
        uuid conversacion_id FK
        uuid remitente_id FK
        text contenido
        timestamp fecha_envio
    }


    %% ─────────────────────────────────────────
    %% RELACIONES — catálogos
    %% ─────────────────────────────────────────

    categorias           ||--o{ lista_actividades      : "tiene"
    catalogo_actividades ||--o{ lista_actividades      : "pertenece a"


    %% ─────────────────────────────────────────
    %% RELACIONES — principales
    %% ─────────────────────────────────────────

    organizaciones ||--o{ usuarios        : "tiene"
    organizaciones ||--o{ cotizaciones    : "tiene"
    organizaciones ||--o{ actividades     : "tiene"
    organizaciones ||--o{ carpetas        : "tiene"
    organizaciones ||--o{ documentos      : "tiene"
    organizaciones ||--o{ conversaciones  : "tiene"

    roles                ||--o{ usuarios         : "define"
    estatus_usuarios     ||--o{ usuarios         : "define"
    regimenes_fiscales   ||--o{ usuarios         : "define"
    usuarios             ||--o{ usuarios         : "contador asignado"

    estatus_cotizacion   ||--o{ cotizaciones     : "define"
    lista_actividades    ||--o{ cotizaciones     : "tipo de servicio"
    usuarios             ||--o{ cotizaciones     : "cliente crea"

    cotizaciones         ||--|| actividades      : "genera (trigger)"
    estatus_actividad    ||--o{ actividades      : "define"
    usuarios             ||--o{ actividades      : "cliente"
    usuarios             ||--o{ actividades      : "contador"

    usuarios             ||--o{ carpetas         : "cliente"

    carpetas             ||--o{ documentos       : "contiene"
    actividades          ||--o{ documentos       : "contiene"
    categoria_documentos ||--o{ documentos       : "categoriza"
    usuarios             ||--o{ documentos       : "cliente"
    usuarios             ||--o{ documentos       : "subido por"

    usuarios             ||--o{ conversaciones   : "cliente"
    usuarios             ||--o{ conversaciones   : "contador"
    usuarios             ||--o{ conversaciones   : "admin"
    cotizaciones         ||--o{ conversaciones   : "sobre cotizacion"
    actividades          ||--o{ conversaciones   : "sobre actividad"

    conversaciones       ||--o{ mensajes         : "contiene"
    usuarios             ||--o{ mensajes         : "remitente"
```

---

## Notas del diagrama

- La relación `cotizaciones → actividades` es `1 a 1` porque el trigger garantiza que una cotización aceptada genera exactamente una actividad.
- `usuarios.contador_id` es una auto-referencia: un usuario de tipo cliente apunta al usuario contador que tiene asignado.
- `conversaciones` tiene tres FK de usuario opcionales (`cliente_id`, `contador_id`, `admin_id`) porque el tipo de conversación determina cuáles aplican: `contador_cliente` usa `contador_id`, `cliente_admin` usa `admin_id`.
- Las tablas de catálogo no tienen relación directa entre sí excepto `categorias ↔ lista_actividades ↔ catalogo_actividades`.
