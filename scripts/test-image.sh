#!/usr/bin/env bash
set -euo pipefail

image=${1:?Usage: test-image.sh IMAGE}
: "${NETWORK:?Set NETWORK to the Docker network containing PostgreSQL}"
: "${TEAPOT_LIMITS_DATABASE_URL:?Set TEAPOT_LIMITS_DATABASE_URL to a disposable test database}"

workdir=$(mktemp -d)
container=
cleanup() {
  local status=$?
  if [[ -n "$container" ]]; then
    if (( status != 0 )); then
      docker logs "$container" >&2 || true
    fi
    docker rm -f "$container" >/dev/null
  fi
  rm -f "$workdir/teapot.toml"
  rmdir "$workdir"
}
trap cleanup EXIT

key=$(openssl rand -hex 32)
docker run --rm "$image" cat config/teapot.example.toml |
  sed -e "s/^hmacKey = .*/hmacKey = \"$key\"/" \
      -e '/^\[gifTranscoding\]/,/^\[/s/^mode = .*/mode = "off"/' > "$workdir/teapot.toml"
chmod 644 "$workdir/teapot.toml"

# Initialize an empty database without any external accounts.
docker run --rm --network "$NETWORK" -e TEAPOT_LIMITS_DATABASE_URL \
  -e TEAPOT_SESSIONS_FILE=/dev/null "$image" import-accounts migrate

container=$(docker run -d --network "$NETWORK" -e TEAPOT_LIMITS_DATABASE_URL \
  -v "$workdir/teapot.toml:/app/config/teapot.toml:ro" -p 127.0.0.1::8080 "$image")
address=$(docker port "$container" 8080/tcp)

for attempt in {1..30}; do
  if code=$(curl -s --max-time 3 -o /dev/null -w '%{http_code}' "http://$address/") \
      && [[ "$code" == 200 ]]; then
    echo "GET / returned HTTP 200"
    exit 0
  fi
  echo "Attempt $attempt failed (HTTP $code)"
  [[ $(docker inspect -f '{{.State.Running}}' "$container") == true ]] || break
  sleep 2
done
exit 1
