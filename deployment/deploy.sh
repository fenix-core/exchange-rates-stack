#!/usr/bin/env bash
#
# Zero-downtime deploy of rest-api / web / frontend with docker-rollout behind the stack's
# Traefik (ADR 0010): new replicas start next to the old ones, Traefik routes to
# them once healthy, the old ones drain (pre-stop hook label) and are removed.
#
# Usage (from deployment/):
#   ./deploy.sh rest-api 0.0.026-alpine     # pin the tag in overwrite.env, then roll out
#   ./deploy.sh web 0.0.007-alpine
#   ./deploy.sh frontend 0.0.005-alpine     # management app (profile `admin`)
#   ./deploy.sh rest-api                    # roll out what .env already pins
#                                           # (+ rest-api-worker when REST_API_APP_ROLE=api)
#   ./deploy.sh all                         # rest-api, then web
#   ./deploy.sh --backup exchange-rates rest-api 0.0.026-alpine
#                                           # `backup-stack run <target>` first
#
# Rollback: the same command with the previous tag.
#
# Requires the docker-rollout CLI plugin (https://github.com/wowu/docker-rollout).

set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE"

DOCKER_ROLLOUT_VERSION="v0.14"
ROLLOUT_TIMEOUT_S="${ROLLOUT_TIMEOUT_S:-180}"

log() { printf '==> %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }
usage() { sed -n '7,17p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }

backup_target=""
while (( $# > 0 )); do
  case "$1" in
    --backup) [[ -n "${2:-}" ]] || usage; backup_target="$2"; shift 2 ;;
    -h|--help) usage ;;
    -*) die "unknown option: $1" ;;
    *) break ;;
  esac
done

service="${1:-}"
tag="${2:-}"
case "$service" in
  rest-api) tag_variable="REST_API_IMAGE_TAG"; services=(rest-api) ;;
  web) tag_variable="WEB_IMAGE_TAG"; services=(web) ;;
  frontend) tag_variable="FRONTEND_IMAGE_TAG"; services=(frontend) ;;
  all) [[ -z "$tag" ]] || die "'all' rolls out the pinned tags; pass a tag per service instead"; services=(rest-api web) ;;
  *) usage ;;
esac

if [[ -n "$tag" ]]; then
  [[ "$tag" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || die "invalid tag: $tag"
  [[ "$tag" != "latest" ]] || die "never deploy 'latest': pin a release tag"
fi

# Check the output, not the exit code: for an unknown command some docker releases
# answer `--help` / `--version` themselves and exit 0.
[[ "$(docker rollout --version 2>&1 || true)" == *"docker-rollout version"* ]] || die "docker-rollout plugin not installed:
  mkdir -p ~/.docker/cli-plugins
  curl -fsSL https://raw.githubusercontent.com/wowu/docker-rollout/${DOCKER_ROLLOUT_VERSION}/docker-rollout \\
    -o ~/.docker/cli-plugins/docker-rollout
  chmod +x ~/.docker/cli-plugins/docker-rollout"

# Pins KEY="value" in overwrite.env (replacing an existing line) so the next
# ./generate-env.sh keeps it.
set_override() {
  local key="$1" value="$2" file="overwrite.env"
  touch "$file"
  if grep -q "^${key}=" "$file"; then
    sed -i "s|^${key}=.*|${key}=\"${value}\"|" "$file"
  else
    printf '%s="%s"\n' "$key" "$value" >> "$file"
  fi
}

env_value() { grep "^$1=" .env | tail -n 1 | cut -d= -f2- | tr -d '"'; }

if [[ -n "$tag" ]]; then
  log "Pinning ${tag_variable}=${tag} in overwrite.env"
  set_override "$tag_variable" "$tag"
fi
./generate-env.sh > /dev/null

# Pull first: a missing tag aborts before anything is touched.
for name in "${services[@]}"; do
  log "Pulling ${name}"
  docker compose pull "$name"
done

if [[ -n "$backup_target" ]]; then
  command -v backup-stack > /dev/null || die "backup-stack not installed (see README, Backups)"
  log "Backup before deploy: backup-stack run ${backup_target}"
  if (( EUID == 0 )); then backup-stack run "$backup_target"; else sudo backup-stack run "$backup_target"; fi
fi

log "Ensuring traefik is up"
docker compose up -d --wait traefik

bind_address="$(env_value TRAEFIK_BIND_ADDRESS)"
[[ "$bind_address" != "0.0.0.0" ]] || bind_address="127.0.0.1"

# Requests one URL through Traefik until it answers (new routes are event-driven,
# but give it a few seconds).
check_through_traefik() {
  local url="$1" attempt
  for attempt in $(seq 1 15); do
    if curl -fsS -o /dev/null --max-time 5 "$url"; then
      log "OK ${url}"
      return 0
    fi
    sleep 2
  done
  die "${url} does not answer through traefik (attempts: ${attempt}) — check: docker compose logs --tail 100 traefik"
}

# REST_API_APP_ROLE=api: the scheduler and the webhook dispatcher live in
# rest-api-worker (one replica, no traffic, nothing to drain through Traefik),
# so it is recreated on the new tag once the HTTP replicas are rolled out.
deploy_worker() {
  if [[ "$(env_value REST_API_APP_ROLE)" == "api" ]]; then
    log "Recreating rest-api-worker (REST_API_APP_ROLE=api)"
    docker compose --profile worker up -d --wait rest-api-worker
    docker compose ps --format 'table {{.Name}}\t{{.Image}}\t{{.Status}}' rest-api-worker
  elif [[ -n "$(docker compose --profile worker ps -q rest-api-worker)" ]]; then
    log "warning: rest-api-worker runs but REST_API_APP_ROLE is not 'api': every replica also runs the jobs"
  fi
}

for name in "${services[@]}"; do
  if [[ -z "$(docker compose ps -q "$name")" ]]; then
    log "${name} is not running: first start"
    docker compose up -d --wait "$name"
  else
    log "Rolling out ${name} (timeout ${ROLLOUT_TIMEOUT_S}s)"
    docker rollout --timeout "$ROLLOUT_TIMEOUT_S" "$name"
  fi

  case "$name" in
    rest-api) check_through_traefik "http://${bind_address}:$(env_value REST_API_EXTERNAL_PORT)/"; deploy_worker ;;
    web) check_through_traefik "http://${bind_address}:$(env_value WEB_EXTERNAL_PORT)/robots.txt" ;;
    frontend) check_through_traefik "http://${bind_address}:$(env_value FRONTEND_EXTERNAL_PORT)/health" ;;
  esac
  docker compose ps --format 'table {{.Name}}\t{{.Image}}\t{{.Status}}' "$name"
done

log "Deploy finished"
