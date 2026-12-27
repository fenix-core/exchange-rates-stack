# ADR 0009 — Convenciones de código y documentación

- **Status:** Aceptado
- **Fecha:** 2026-05-03

## Contexto

El proyecto va a tener múltiples contributors y herramientas de IA generando código. Sin convenciones explícitas, el codebase termina mezclando idiomas (español/inglés), nombres ambiguos (`i`, `x`, `data`) y READMEs que duplican información que ya está en specs. Necesitamos reglas explícitas que la IA y los devs respeten desde el día uno.

## Decisión

### 1. Idioma

| Contexto | Idioma |
|---|---|
| **Código fuente** (identificadores: variables, funciones, structs, traits, enums, módulos, archivos) | **Inglés siempre.** |
| **Comentarios en código** (`//`, `///`, `/* */`, doc-comments rustdoc/godoc/etc.) | **Inglés siempre.** |
| **Mensajes de log y error técnicos** (`tracing::info!`, `panic!`, retornos `Err(...)` técnicos) | **Inglés siempre.** |
| **Mensajes de error a clientes API** (problem+json `detail`) | **Inglés** (clientes son devs internacionales). |
| **Documentación AI / specs / ADRs / playbooks** (`.ai/**/*.md`) | **Español** (audiencia es el equipo y owner). |
| **Nombres de archivos en specs/playbooks/ADRs** | **Inglés** (`new-provider.md`, no `nuevo-proveedor.md`). |
| **READMEs (`README.md` + `README.es.md`)** | Cada uno en su idioma. |
| **Mensajes de UI / app móvil / web frontend** | **Multi-idioma vía i18n** (planeado, no implementado aún). |
| **Commit messages, PR titles/descriptions** | **Inglés.** |

**Excepción única:** nombres propios — bancos, monedas, lugares, referencias regulatorias — se escriben tal cual son oficialmente:
- `BCV` (Banco Central de Venezuela), no `CentralBankOfVenezuela`.
- `VES` (Bolívar Soberano ISO 4217), no traducir.
- `dólar paralelo`, `tasa BCV` quedan en español si son términos del dominio venezolano.
- Strings de display que mostremos al usuario final pueden estar en su idioma (vía i18n).

### 2. Naming descriptivo

**Regla:** los identificadores deben hacer **legible la intención** de un dev que lee el código por primera vez. Optimizar para lectura, no escritura.

#### Variables / parámetros

| ❌ Evitar | ✅ Preferir |
|---|---|
| `i`, `j`, `k` (como índices generales) | `index`, `currency_index`, `attempt_index` |
| `x`, `y`, `tmp`, `data`, `info` | nombres específicos del concepto |
| `arr`, `lst`, `obj` | `currencies`, `rates`, `provider_metadata` |
| Abreviaciones no estándar (`usr`, `pwd`, `cfg`) | `user`, `password`, `config` |

**Aceptable** sin renombrar:
- `i` / `j` en bucles **muy locales** (3-5 líneas) y matemáticos, donde el contexto deja clara la intención.
- Acrónimos estándar: `id`, `url`, `db`, `http`, `tcp`, `ip`, `iso2`, `uuid`, `dto`.
- Nombres cortos para tipos genéricos: `T`, `E`, `K`, `V` en parámetros de tipo.

#### Funciones / métodos

- Verbo + sustantivo: `fetch_rates`, `parse_csv`, `validate_currency`.
- Booleanos: `is_active`, `has_expired`, `should_retry`.
- Acceso/transformación: `to_string`, `into_iter`, `as_bytes`, `from_env`.

#### Tipos (structs, enums, traits)

- `PascalCase`. Sustantivos para structs (`RateResponse`, `ProviderRegistry`).
- Adjetivos o nombres-rol para traits (`ExchangeProvider`, `IntoResponse`).
- Variants de enum descriptivos (`ProviderError::NoChange`, no `ProviderError::E1`).

#### Iteración descriptiva

```rust
// ❌ aceptable pero menos legible
let items = vec![1, 2, 3];
for i in 0..items.length {
    let x = items[i];
    println!("{x}");
}

// ✅ preferido en Rust
let items = vec![1, 2, 3];
for (index, item) in items.iter().enumerate() {
    println!("index={index} item={item}");
}

// ✅ aún mejor cuando no necesitás el índice
let items = vec![1, 2, 3];
for item in &items {
    println!("{item}");
}
```

### 3. README structure

Existen dos READMEs: [`README.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/README.md) (inglés) y [`README.es.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/README.es.md) (español). Ambos contienen **solo lo esencial** para arrancar el proyecto:

**Secciones obligatorias:**
1. **Título + descripción de 1-2 líneas** del proyecto.
2. **Variables de entorno** que se usan (referencia a `.env.example`, no duplicar).
3. **Puertos de arranque** (default y override).
4. **Cómo iniciar el proyecto** (3-5 comandos máximo: `docker compose up` o `cargo run`).
5. **Enlaces a documentación**: la mayoría apuntan a `.ai/` para specs, roadmap, ADRs, etc.

**Secciones que NO deben estar en el README:**
- Roadmap detallado → vive en [`.ai/ROADMAP.md`](../ROADMAP.md).
- Specs técnicas → viven en [`.ai/specs/`](https://github.com/fenix-core/exchange-rates-api/tree/main/.ai/specs).
- Decisiones arquitectónicas → viven en [`.ai/decisions/`](https://github.com/fenix-core/exchange-rates-api/tree/main/.ai/decisions).
- Modelo de negocio / pricing → vive en [`.ai/context/`](https://github.com/fenix-core/exchange-rates-api/tree/main/.ai/context).
- Listado completo de endpoints → vive en Swagger UI (`/docs`) cuando esté implementado.

**Razón:** un README sobrecargado es ignorado. Información que va a quedar desactualizada porque cambia (roadmap, pricing) NO se commitea al README.

### 4. Internacionalización (i18n) — placeholder

**Estado actual:** no se requiere i18n. La API responde con campos técnicos en inglés (`rate`, `currency`, `published_at`) y mensajes de error en inglés.

**Cuándo se va a necesitar:**
- App móvil con usuarios finales no técnicos → mensajes en su idioma.
- Web frontend (landing, dashboard) → multi-idioma para LATAM (al menos español + inglés, posiblemente portugués para BR).
- Emails transaccionales (verificación, alerts) → idioma del usuario.

**Cuando llegue el momento, evaluar:**
- Backend Rust: crate `fluent-rs` (Mozilla Project Fluent) o `i18n-embed`.
- Frontend Nuxt (`exchange-rates-web`): `@nuxtjs/i18n` cuando haga falta más de un idioma.
- Mobile Flutter: `flutter_localizations` + `intl` package (built-in).

**No prematurar.** Cuando aparezca el primer string que necesite traducción real, abrir un ADR específico de i18n.

## Aplicación a código existente

**Auditoría 2026-05-03** post-migración a Axum:
- Comentarios en español en `src/error.rs`, `src/main.rs`, `src/v1/root.rs`, `src/v1/ve/sources.rs`, `src/v1/ve/bcv/mod.rs` → **traducidos a inglés**.
- Identificadores ya estaban en inglés (`AppError`, `RateResponse`, `fetch_bcv_rates`, etc.) — sin cambios necesarios.

**Forward-looking:** todo PR nuevo debe pasar este checklist (parte del code review):
- [ ] Identificadores en inglés.
- [ ] Comentarios en inglés.
- [ ] Mensajes log/error técnicos en inglés.
- [ ] Naming descriptivo, sin `i`/`j`/`x` salvo en bucles locales.

## Reglas operativas

1. **Code review:** rechazar PRs con comentarios en español o nombres no descriptivos. Excepción: nombres propios (BCV, BCRA, etc.).
2. **Playbooks de IA** (`.ai/playbooks/*`): incluir esta convención en el checklist final de cada playbook.
3. **Generación de código por IA:** instruir explícitamente "comentarios en inglés, nombres descriptivos en inglés" en cada prompt si la IA tiende a defaultear a español.
4. **No traducir nombres propios** del dominio: `BCV`, `BCRA`, `Banrep`, `Banxico`, `dolartoday`, `binance_p2p`, etc.
5. **README**: si una sección crece más de ~30 líneas, mover a `.ai/` y reemplazar por un link.

## Consecuencias

### Positivas
- Codebase consistente, navegable por contributors no hispano-hablantes.
- IA puede leer su propio output sin confusión de idiomas mezclados.
- READMEs concisos = más leídos = onboarding más rápido.
- Documentación viva donde corresponde: roadmap/specs en `.ai/`, no en README.

### Negativas
- Devs que prefieren español en código tienen que adaptarse (curva mínima).
- Algunos términos del dominio (banco, casa de cambio) traducidos pierden matiz local — mitigado por la excepción de nombres propios.
- Los READMEs minimal pueden parecer "vacíos" a primera vista — compensado por links claros a `.ai/`.

## Referencias

- Auditoría inicial post-migración Axum: aplicada en commit subsiguiente a este ADR.
- README structure: ver [`README.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/README.md) y [`README.es.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/README.es.md).
- Playbooks que aplican esta convención: [`new-provider.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/playbooks/new-provider.md), [`new-endpoint.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/playbooks/new-endpoint.md), [`new-migration.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/playbooks/new-migration.md).
