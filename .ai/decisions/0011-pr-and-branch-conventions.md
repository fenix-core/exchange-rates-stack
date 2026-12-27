# ADR 0011 — Convenciones de Pull Request y ramas (Gitflow)

- **Status:** Aceptado
- **Fecha:** 2026-05-21

> **Enmendado por el [ADR 0018](0018-single-pr-proposal.md):** un solo título y una sola rama, y el cuerpo no repite el título.

## Contexto

Se necesita una convención uniforme para nombrar ramas y redactar Pull Requests que sea legible en el historial de GitHub y **reproducible por IA en cada sesión**. Adoptada del estándar usado en otros proyectos del workspace (`optisalud-plus-backend` ADR 0004), adaptada al stack Rust de este repo.

## Decisión

### Regla cero — nunca commits directos a `main`

Todo cambio entra a `main` **únicamente vía Pull Request**. Sin excepciones, incluso para hotfixes urgentes o "cambios obvios" de una sola persona.

Razones:
- Historial de `main` limpio (un squash-merge semántico por PR, no commits WIP sueltos).
- CI corre antes del merge → atrapa fallos antes de manchar `main`.
- Cada cambio queda con descripción persistente y discusión asociada al PR.
- Habilita rollback granular vía `gh pr revert <N>`.

Flujo correcto siempre:

```bash
git checkout main
git pull origin main
git switch -c <tipo>/<descripción-kebab-case> --no-track origin/main
# ... cambios + commits locales ...
git push -u origin <tipo>/<descripción-kebab-case>
gh pr create
```

Para hotfixes, usar prefijo `hotfix/...` y PR de aprobación rápida — el costo extra es <1 min y mantiene la disciplina.

**Enforcement client-side**: [`.githooks/pre-push`](https://github.com/fenix-core/exchange-rates-api/blob/main/.githooks/pre-push) rechaza cualquier `git push` cuyo destino sea `refs/heads/main`. Activación one-time por clone: `git config core.hooksPath .githooks`. Branch Protection / Rulesets de GitHub son paid-only en repos privados (incompatibles con [ADR 0007 — Only free tools](0007-only-free-tools.md)), por eso el hook local es el mecanismo gratuito que cierra el agujero. Bypass de emergencia disponible vía `git push --no-verify` (explícito a propósito, no oculto).

### Nomenclatura de ramas (Gitflow simplificado)

```
<tipo>/<descripción-corta-en-kebab-case>
```

| Tipo | Cuándo usarlo |
|---|---|
| `feature/` | Nueva funcionalidad (provider, endpoint, módulo) |
| `fix/` | Corrección de bug en desarrollo |
| `hotfix/` | Corrección urgente sobre producción (`main`) |
| `chore/` | CI/CD, Dockerfiles, dependencias, configuración, docs |
| `refactor/` | Refactor sin cambio de comportamiento observable |
| `release/` | Preparación de versión (bump, changelog) |

Ejemplos:

```
feature/bcra-argentina-provider
feature/rsql-filtering-history
fix/bcv-scraper-date-parse-fallback
chore/gh-actions-cache-optimization
chore/catalog-schema-refinements
refactor/f64-to-decimal-models
hotfix/cors-missing-header
```

### Formato del Pull Request

**Título** — Conventional Commits:

```
<tipo>: <descripción imperativa en mayúscula inicial, máx 70 chars>
```

Ejemplos (tomados del historial real del repo):

```
feat: Add BCV provider
fix: Publish docker images
feat: Change `f64` by `Decimal`
chore: Catalog schema refinements (code, region, dial_code)
refactor: Move docker-compose into docker/ folder
```

**Contenido** (copy-paste directo en GitHub):

````markdown
feat: Add BCV provider

## Summary

- <bullet qué se hace y por qué — una línea>
- <bullet>
- <bullet>

## Changes

- `src/providers/ve/bcv.rs` — descripción
- `migrations/YYYYMMDDHHMMSS_*.sql` — descripción
- `.ai/specs/06-providers.md` — descripción

## Test plan

- [ ] Caso feliz: request válido → comportamiento esperado
- [ ] Validación: campo requerido faltante → 400 problem+json
- [ ] `cargo build` limpio (CI verde)
- [ ] `cargo test --bin exchange-rate-api` pasa
````

> **Regla clave:** la primera línea del contenido **repite el título exacto del PR**. Esto hace que el merge commit en `main` sea legible sin abrir el PR (especialmente útil cuando se usa squash-merge).

### Sugerencias múltiples al generar PR vía IA

Cuando la IA genera un PR debe entregar **tres bloques de contenido en este orden**:

1. **≥3 títulos alternativos** (Conventional Commits + ≤ 70 caracteres).
2. **Body completo del PR** (primera línea = título elegido).
3. **≥3 nombres de rama alternativos** al final (formato `<tipo>/<descripción-kebab>`).

**Reglas de formato** (críticas para copy-paste sin fricción):

- **Cada opción** (título o rama) va en **su propio bloque de código** — un bloque por opción, no múltiples opciones en un mismo bloque.
- **Sin numeración**, sin prefijos (`1.`, `-`, `>`), sin texto explicativo dentro del bloque.
- El humano hace click en el botón "copy" del bloque (o select-all) y pega tal cual en `git checkout -b ...` o en el campo de GitHub.

**¿Por qué los nombres de rama al final?** El lector primero entiende el cambio (título + body) y después elige el nombre de la rama con contexto completo. Operacionalmente la rama se crea antes del PR, pero la presentación al humano sigue el flujo cognitivo: qué es esto → qué hace → cómo lo voy a llamar.

#### Ejemplo

Para un PR que renombra `iso2 → code` y agrega `region` a `countries`:

**Títulos sugeridos** (elegir uno, copiar sin modificar):

```
feat: Rename iso2 to code and add region to countries
```

```
refactor: Standardize country code naming (iso2 → code) + region
```

```
chore: Country catalog schema refinements (code, region)
```

**Body del PR** (acá iría el cuerpo formateado per [Formato del Pull Request](#formato-del-pull-request)).

**Ramas sugeridas** (elegir una, copiar sin modificar):

```
feature/countries-region-and-code-rename
```

```
refactor/standardize-country-code-naming
```

```
chore/catalog-schema-refinements
```

#### Criterios para variar las opciones (aplica a ramas y títulos)

- **Distinto prefijo de tipo** (`feature` vs `refactor` vs `chore` en ramas; `feat` vs `refactor` vs `chore` en títulos). El tipo afecta semver, changelog y descubribilidad del PR.
- **Distinto nivel de detalle** (qué se cambió vs por qué se cambió).
- **Distinta forma verbal** (`add-x`, `standardize-y`, `refine-z`).
- **Distinto foco** (pieza más visible al lector vs motivación de fondo).

El humano elige el ángulo correcto para ese cambio específico. La IA **no debe** presentar una sola opción salvo cuando el cambio es completamente unívoco (single-line fix evidente).

**Regla de coherencia rama ↔ título**: idealmente la rama elegida y el título elegido comparten el mismo tipo de prefijo (`feature/foo-bar` ↔ `feat: Do foo bar`). No es bloqueante si por contexto del lector el título queda mejor con otro tipo, pero la IA debe ofrecer al menos una pareja coherente entre las 3 opciones de cada lista.

## Por qué

- **Conventional Commits** permite generar CHANGELOG automático y determinar semver de forma mecánica.
- **Gitflow simplificado** (sin `develop`) se adapta a un equipo pequeño y al ciclo de releases con GitHub Releases.
- **Título repetido** en el cuerpo garantiza que el squash-merge message incluye el contexto completo (visible en el log sin abrir PRs).
- **Múltiples sugerencias (rama + título) por IA** evitan que la primera ocurrencia del modelo "lock-in"-ee la framing del cambio; el humano elige el ángulo más útil para futuros lectores del historial.
- **Copy-paste ready** (sin numeración ni texto envolvente dentro de los bloques) reduce la fricción del workflow IA → terminal/GitHub a triple-click + Ctrl-V.

## Alternativas

- **Trunk-based sin gitflow:** más simple pero pierde trazabilidad por tipo de cambio.
- **Gitflow completo con `develop`:** innecesariamente complejo para un equipo de 1-3 personas.
- **PR sin convenciones:** rechazado — el historial se vuelve ilegible y rompe la posibilidad de generar changelog automático.

## Consecuencias

- Toda rama nueva se crea con prefijo de tipo antes de trabajar (`git checkout -b feature/...`).
- Todo PR generado por IA sigue esta secuencia obligatoria:
  1. **≥3 títulos sugeridos**, cada uno en su propio bloque de código.
  2. **Body completo del PR**, cuyo primer renglón **repite** el título elegido.
  3. **≥3 nombres de rama sugeridos al final**, cada uno en su propio bloque de código.
- El título del PR es también el mensaje del squash-merge commit en `main`.
- La IA debe ofrecer títulos, cuerpo y ramas en formato directamente pegable: **cada opción aislada en su bloque**, sin numeración ni texto envolvente, sin requerir edits del humano antes de usarlos en GitHub ni en `git checkout -b`.
