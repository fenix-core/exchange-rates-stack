# Tareas transversales (independientes de fase)

> Canonical de tareas que no pertenecen a una fase específica del roadmap. Convenciones P/C y criterios viven en [`../checklist.md`](../checklist.md).
> Vista por dominio: [`../checklist-vertical.md`](../checklist-vertical.md).

<!-- resumen-totales:start -->
| Tareas | Hechas | Pendientes | % avance | Estado |
|---|---|---|---|---|
| 37 | 12 | 25 | 32% | 🟡 En progreso |
<!-- resumen-totales:end -->

## CI/CD

- [ ] [P1/C2] GitHub Actions: `cargo test`, `cargo clippy`, `cargo fmt --check` — parcial: `ci.yaml` corre tests (unitarios + integración) y clippy con `-D warnings`. **Falta `cargo fmt --check`**: está comentado hasta el PR que formatee el código.
- [ ] [P1/C3] CI workflow de release: build multi-arch + push Docker Hub (GHCR opt-in, ver spec 14 y ADR 0014) — parcial: `publish.yaml` corre la CI y publica en Docker Hub en cada Release. **Falta multi-arch**: solo `linux/amd64`; `linux/arm64` cuando haya hosts ARM.
- [ ] [P1/C2] CI offline builds con `cargo sqlx prepare` + `.sqlx/` commit
- [x] [P0/C1] `publish.yaml`: `docker/metadata-action@v6` con `flavor: latest=false` + `enable=${{ !github.event.release.prerelease }}` para que `:alpine` y `:latest` no se muevan en prereleases (2026-05-20). Tags versionados siempre suben (`vX.Y.Z-alpine`, `vX.Y.Z`). Cache GHA scope separado por flavor (`-alpine` / `-debian`).
- [x] [P0/C1] `migrations/` agregado al `COPY` en `alpine.Dockerfile` y `debian.Dockerfile` — requerido por `sqlx::migrate!()` que embebe los `.sql` en compile-time (2026-05-20).
- [x] [P0/C2] Fix cache de deps en Dockerfiles: dummy build de alpine ahora usa `--target x86_64-unknown-linux-musl` + `RUSTFLAGS="-C target-feature=+crt-static"` (antes compilaba para host → cache inservible); `rm -rf target/.../deps/*` reemplazado por borrado selectivo de solo los artefactos del crate placeholder, preservando deps de terceros (2026-05-20).
- [x] [P2/C1] ~~`publish.yaml`: separar scope de cache GHA por `matrix.platform`~~ — N/A desde 2026-10-04 (#65): se compila una sola plataforma (`linux/amd64`) y el scope es por variante (`image-alpine` / `image-debian`).
- [ ] [P2/C2] Dependabot config (auto-update minor versions)
- [x] [P2/C3] Auditoría de CVEs en CI — 2026-10-04 (#65): `cargo deny check licenses advisories` (en vez de `cargo-audit`), **solo advertencia**, no bloquea.

## Documentation / DX

- [ ] [P2/C2] Doc comments rustdoc en módulos públicos (`///` con ejemplos)
- [ ] [P2/C2] CONTRIBUTING.md (basado en [ADR 0009](../decisions/0009-code-conventions.md))
- [ ] [P2/C3] Setup script `scripts/dev-setup.sh` (provision local: PG, Redis, seeds)

## Deployment

- [x] [P0/C3] Provisión VPS Contabo Cloud VPS 20 — Ubuntu corriendo, app servida en https://rates-api.jeaninformatico.com/ (2026-05-20). Ver [ADR 0008](../decisions/0008-infrastructure.md).
- [x] [P0/C1] Cloudflare DNS + registrar de `jeaninformatico.com` apuntando al VPS (2026-05-20).
- [ ] [P2/C2] Setup Cloudflare R2 (bucket creado + credenciales en CI) — pendiente, no urgente hasta tener exports/backups grandes.
- [x] [P0/C2] TLS automático Let's Encrypt vía **nginx-proxy-manager** al borde (decisión per [ADR 0010](../decisions/0010-proxy-two-tier.md), no Traefik). NPM ya manejaba otros subdominios del VPS (2026-05-20).
- [x] [P0/C3] Setup Traefik **interno** dentro del stack para balanceo de réplicas + service discovery por labels Docker. Red `secure_proxy_network` external compartida con NPM. Ver [ADR 0010](../decisions/0010-proxy-two-tier.md). (2026-10-18, [exchange-rates-stack#2](https://github.com/fenix-core/exchange-rates-stack/pull/2): `traefik:v3.7.15`, solo puertos en loopback; NPM → `exchange-rates_traefik:8181|3000`; `TRUSTED_PROXY_HOPS=2`.)
- [ ] [P1/C2] Actualizar [`../specs/14-infrastructure.md`](../specs/14-infrastructure.md) reflejando el modelo 2-capas (NPM al borde + Traefik per-stack) per ADR 0010.
- [x] [P0/C3] Deploy script `deploy/deploy.sh` con docker-rollout (requiere Traefik interno listo). (2026-10-18, `deployment/deploy.sh` en [exchange-rates-stack#2](https://github.com/fenix-core/exchange-rates-stack/pull/2): drenado por label, backup previo opcional; la CI hace un rollout con 2 réplicas bajo carga y exige 0 requests fallidos. Requirió [#74](https://github.com/fenix-core/exchange-rates-api/pull/74): las migraciones fallaban en cada reinicio.)
- [x] [P0/C2] Backup automatizado: cron + `pg_dump` + retención 30 días (aplica cuando Postgres esté en prod). — 2026-10-18: resuelto con `backup-stack` (timers systemd, `age`, S3/R2) en vez de un cron propio; target `deployment/backup/exchange-rates.env.example` en [exchange-rates-stack#2](https://github.com/fenix-core/exchange-rates-stack/pull/2) (3×/día, `KEEP_LAST=90` ≈ 30 días). Instalado en el VPS el 2026-12-28.
- [ ] [P1/C2] Disaster recovery runbook (`playbooks/disaster-recovery.md` — pendiente).
- [x] [P1/C2] Test de restore mensual programado. — 2026-10-18: configurado en el mismo target (`RESTORE_TEST_SCHEDULE`, valida tablas de `app` y que `app.rates` no esté vacía). Instalado en el VPS el 2026-12-28; la primera prueba salió bien.

## Compliance / Legal

- [ ] [P1/C2] Revisión TOS scraping BCV y otros bancos centrales (riesgo legal)
- [ ] [P1/C2] Privacy Policy + Terms of Service (web + mobile)
- [ ] [P2/C3] GDPR-ready: data export endpoint para usuarios EU futuros
- [ ] [P2/C3] Cookie consent banner (web)

## Scheduler abstraction (wishlist)

> Pensado para fase post-Fase 8 o cuando la carga de jobs justifique externalizar el cron engine.
> Permitir swappear entre `tokio-cron-scheduler` (in-process, default) y schedulers externos
> (dkron, rundeck, n8n, airflow, otros). El backend concreto se decide al implementar
> con un ADR documentando criterios (carga, observabilidad, ops cost, lenguaje del equipo).

- [ ] [P3/C2] Escribir ADR `scheduler-backend` (con el siguiente número libre; el 0012 ya es la licencia) enumerando candidatos (tokio-cron-scheduler, dkron, rundeck, n8n, airflow) y criterios de selección — sin congelar elección.
- [ ] [P3/C4] Diseñar trait `SchedulerBackend` (`schedule_job` / `cancel_job` / `list_jobs` / `name`) en `src/scheduler/mod.rs` para abstraer el motor de cron.
- [ ] [P3/C2] Implementar `TokioCronSchedulerBackend` (default in-process, envuelve el código existente sin cambiar comportamiento).
- [ ] [P3/C2] Selector por env: `SCHEDULER_BACKEND=tokio_cron_scheduler|dkron|rundeck|n8n|airflow` + config opcional (URL, token).
- [ ] [P3/C3] Adaptador `DkronBackend` — distributed cron en Go, REST API.
- [ ] [P3/C3] Adaptador `RundeckBackend` — Java-based job scheduler, REST API.
- [ ] [P3/C3] Adaptador `N8nBackend` — webhook trigger desde n8n hacia API.
- [ ] [P3/C4] Adaptador `AirflowBackend` — DAG trigger via REST API.
- [ ] [P3/C3] Tabla `scheduler_config` en DB (`backend_type` enum, `connection_url`, `auth_token_encrypted`, `is_active`) para configuración persistente — alternativa a env-only, útil para multi-backend o cambios sin redeploy.
- [ ] [P3/C2] Endpoint REST callback `POST /v1/internal/scheduler/trigger/{provider_code}` con auth HMAC para que schedulers externos disparen jobs.
- [ ] [P3/C2] Actualizar [`../specs/07-scheduler.md`](https://github.com/fenix-core/exchange-rates-api/blob/main/.ai/specs/07-scheduler.md) documentando los backends + tabla de pros/contras (in-process vs externo).
