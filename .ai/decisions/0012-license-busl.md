# ADR 0012 — Relicenciamiento de Apache-2.0 a BUSL-1.1

- **Status:** Aceptado
- **Fecha:** 2026-07-20
- **Supersede parcialmente:** la elección de licencia implícita del repo (Apache-2.0, archivo `LICENCE`, desde 2025-06)

## Contexto

El repo nació bajo **Apache-2.0**. El [ROADMAP](../ROADMAP.md) (punto 11 de riesgos) ya anticipaba el problema: *"el repo tiene Apache 2.0. Si se monetiza, considerar BUSL o split (core OSS, cloud propietario)"*.

El producto avanza hacia un SaaS con planes pagos (Fase 5+), tier Developer/Distributor B2B (Fase 7) y plugins distribuibles (Fase 8). Apache-2.0 permite que cualquiera tome el código, levante un servicio idéntico y compita con la oferta hosteada — sin obligación de contribuir ni de pagar. Para un proyecto de un solo mantenedor, cuyo diferenciador es justamente el servicio operado, eso es un riesgo existencial.

Al mismo tiempo, cerrar el código del todo tiene costos reales: pierde auditabilidad, dificulta la adopción por desarrolladores y contradice el espíritu de transparencia del producto (una API de tasas de cambio "confiable y verificable").

## Decisión

**El proyecto se licencia bajo Business Source License 1.1 (BUSL-1.1)**, con estos parámetros:

| Parámetro | Valor |
|---|---|
| **Licensor** | `fenix-core` |
| **Licensed Work** | `exchange-rate-api`, (c) 2026 fenix-core |
| **Additional Use Grant** | Uso en producción permitido, **salvo** ofrecer el software a terceros de forma hosteada o embebida como servicio comercial de tasas de cambio que compita con la oferta del Licensor |
| **Change Date** | `2030-07-20` (4 años — el máximo que permite BUSL) |
| **Change License** | **Apache-2.0** |

Archivos:
- [`LICENSE`](https://github.com/fenix-core/exchange-rates-api/blob/main/LICENSE) — BUSL-1.1. El texto legal es el canónico de SPDX **sin alterar**; solo el bloque `Parameters` es propio del proyecto.
- [`LICENSE-APACHE`](https://github.com/fenix-core/exchange-rates-api/blob/main/LICENSE-APACHE) — Apache-2.0, conservado porque es la **Change License** (renombrado desde `LICENCE`, preservando historial git).
- `Cargo.toml` → `license = "BUSL-1.1"` (identificador SPDX válido). Se eliminó `license-file`: cargo emite warning si se declaran ambos.

## Por qué BUSL y no otra opción

- **No es open source, y hay que decirlo.** BUSL-1.1 **no está aprobada por la OSI**. Es *source-available*: el código es legible, auditable y forkeable, pero el uso competitivo en producción requiere licencia comercial. La documentación debe decirlo explícitamente y no llamarlo "open source".
- **Conversión automática garantizada.** Cada versión pasa a Apache-2.0 a más tardar 4 años después de publicarse. No es un cierre permanente: es un retraso acotado y contractualmente exigible.
- **Apache-2.0 como Change License cumple el Covenant 1** de BUSL, que exige una licencia "compatible con GPL v2 **o posterior**". Apache-2.0 es compatible con GPLv3, así que califica. Además es la licencia que el repo ya tenía, con lo que la conversión no sorprende a nadie y mantiene la concesión expresa de patentes.
- **El Additional Use Grant es deliberadamente amplio.** Se restringe *solo* el caso competitivo (ofrecer un servicio de tasas rival). Uso interno, self-hosting, integración en productos propios y evaluación quedan libres. Es el modelo HashiCorp/Sentry: protege el SaaS sin ahuyentar a la mayoría de los usuarios.

## Consecuencias

**Positivas**
- Protege el modelo de negocio antes de que exista revenue (pre-revenue hasta Fase 5).
- Mantiene el código auditable — relevante para una API financiera donde la verificabilidad es parte del producto.
- Compromiso creíble con la comunidad vía la conversión a Apache-2.0.

**Negativas / a asumir**
- **GitHub no muestra badge de licencia OSI**; algunas políticas corporativas vetan software no-OSI. Se pierde parte de la adopción empresarial.
- **No se puede publicar en crates.io** como crate open source convencional (hoy es irrelevante: `publish = false`).
- **Aumenta la fricción para contribuciones externas**: quien contribuye a un proyecto BUSL suele requerir un CLA. Si aparecen contribuidores, hay que definirlo.

**Restricciones que este ADR NO cambia**
- **No es retroactivo.** Todo lo publicado bajo Apache-2.0 sigue bajo Apache-2.0 de forma irrevocable; quien lo obtuvo conserva esos derechos, incluido forkear. El cambio solo aplica a versiones futuras.
- **Requiere titularidad del copyright.** Válido mientras el código sea de `fenix-core`. Contribuciones de terceros bajo Apache-2.0 no se relicencian unilateralmente.
- **No relaja la incompatibilidad con copyleft.** Sigue prohibido incorporar código GPL/AGPL: bajo Apache la compatibilidad con GPL es unidireccional, y bajo BUSL no hay compatibilidad alguna. Ver el anexo de procedencia en [spec 15](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/15-provider-binance-p2p.md#anexo-a--procedencia-y-licencia).
- **No entra en conflicto con [ADR 0007](0007-only-free-tools.md)**, que regula las herramientas que el proyecto **consume**, no la licencia que **emite**.

## Alternativas consideradas

| Opción | Por qué se descartó |
|---|---|
| **Seguir en Apache-2.0** | No protege contra un competidor que hostee el mismo servicio. Es el riesgo que el ROADMAP ya había señalado. |
| **AGPLv3** | Cierra el "SaaS loophole" obligando a liberar el fuente a los usuarios del servicio, pero **no impide** que un competidor opere el servicio; solo lo obliga a publicar sus cambios. Además contamina a los integradores y complica los plugins distribuibles. |
| **Propietario / código cerrado** | Pierde auditabilidad y adopción por desarrolladores; contradice la propuesta de valor de transparencia. |
| **Open-core (core OSS + cloud propietario)** | Mencionado en el ROADMAP como alternativa. Exige mantener la frontera entre core y features de pago, lo que para un mantenedor solo es sobrecarga permanente. Reevaluable si el equipo crece. |

## Pendientes derivados

- [ ] Definir CLA si aparecen contribuidores externos.
- [ ] Definir el proceso de licenciamiento comercial (contacto y términos) cuando arranque Fase 5.
- [ ] Revisar en cada release que el bloque `Parameters` tenga la `Change Date` correcta para esa versión (cada versión convierte en su propia fecha).
