#!/usr/bin/env bash
# Run the tests in test/live/ against a new, throwaway Paperless-ngx container.
# See docs/server-tests.md.
set -euo pipefail

if [[ ! ${1:-} =~ ^(latest|[0-9]+\.[0-9]+\.[0-9]+)$ ]]; then
  echo "Usage: $0 <Paperless-ngx image tag, such as 2.20.0 or latest>" >&2
  exit 2
fi
tag=$1
cd "$(dirname "$0")/.."
name="paperless-go-server-tests-$$"

if [[ $tag == latest ]] ||
  [[ $(printf '%s\n' 2.16.0 "$tag" | sort -V | head -1) == 2.16.0 ]]; then
  tests=(test/live/{csrf,inbox_fresh,share_links,sign_in,template}_live_test.dart)
else
  tests=(test/live/old_server_live_test.dart)
fi

cleanup() {
  local status=$?
  if ((status != 0)); then docker logs --tail 40 "$name" 2>&1 || true; fi
  docker rm -f -v "$name" "$name-redis" >/dev/null 2>&1 || true
  docker network rm "$name" >/dev/null 2>&1 || true
}
trap cleanup EXIT

docker network create "$name" >/dev/null
docker run -d --name "$name-redis" --network "$name" redis:8 >/dev/null
# From 3.0 on, five sign-ins a minute are allowed; the tests need more.
docker run -d --name "$name" --network "$name" -p 127.0.0.1::8000 \
  -e PAPERLESS_REDIS="redis://$name-redis:6379" \
  -e PAPERLESS_SECRET_KEY="$(openssl rand -hex 32)" \
  -e PAPERLESS_TOKEN_THROTTLE_RATE=1000/min \
  "ghcr.io/paperless-ngx/paperless-ngx:$tag" >/dev/null
docker inspect "$name" --format \
  'Paperless-ngx {{index .Config.Labels "org.opencontainers.image.version"}} ({{.Image}})'

url="http://$(docker port "$name" 8000/tcp | head -1)"
ready=false
for ((i = 0; i < 90; i++)); do
  if curl -sf -m 5 -o /dev/null "$url/accounts/login/"; then
    ready=true
    break
  fi
  sleep 2
done
$ready || { echo "The server did not start" >&2; exit 1; }

# One file at a time: they share the server.
PAPERLESS_TEST_URL=$url PAPERLESS_TEST_CONTAINER=$name \
  flutter test --no-pub -j 1 -r expanded "${tests[@]}"
