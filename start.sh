#!/usr/bin/env bash
# Render redirect test: WSS -> ECraftXProxy -> PicoLimbo.
# /bagel or bagel makes the proxy send an Eagler redirect to wss://bagelsmp.com.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
MC_PORT="${MC_PORT:-25565}"
PUBLIC_PORT="${PORT:-10000}"
ADVERTISED_NAME="${ADVERTISED_NAME:-Bagel redirect test}"
LIMBO_DIR="${LIMBO_DIR:-/tmp/picolimbo}"

if [[ -n "${RENDER_EXTERNAL_HOSTNAME:-}" ]]; then
  ADVERTISED_IP="wss://${RENDER_EXTERNAL_HOSTNAME}"
else
  ADVERTISED_IP="${ADVERTISED_IP:-ws://127.0.0.1:${PUBLIC_PORT}}"
fi

mkdir -p "$LIMBO_DIR"
cp -f "$ROOT/picolimbo/server.toml" "$LIMBO_DIR/server.toml"
cp -f "$ROOT/picolimbo/spawn.schem" "$LIMBO_DIR/spawn.schem"
sed -i "s/^bind = .*/bind = \"127.0.0.1:${MC_PORT}\"/" "$LIMBO_DIR/server.toml"

cat > /tmp/ecraftxproxy.toml <<EOF
listen_addr = "0.0.0.0:${PUBLIC_PORT}"
advertised_ip = "${ADVERTISED_IP}"
advertised_name = "${ADVERTISED_NAME}"
backend_addr = "127.0.0.1:${MC_PORT}"
virtual_host = "127.0.0.1"
server_verify_code = ""
minecraft_protocol = -1
protocol_routes = {}
proxy_protocol = false
proxy_protocol_version = "v2"
cloudflare_real_ip_header = false
trusted_proxies = ["127.0.0.1/32", "::1/128"]
max_connections = 32
voice_chat_enabled = false
voice_ice_servers = []
welcome_message = "Type /bagel to redirect to bagelsmp."
min_protocol = 47
max_protocol = 777

[redirects]
bagel = "wss://bagelsmp.com"
EOF

wait_port() {
  local host="$1" port="$2" name="$3" tries="${4:-120}"
  for _ in $(seq 1 "$tries"); do
    if (echo >"/dev/tcp/${host}/${port}") >/dev/null 2>&1; then
      echo "start: ${name} is listening on ${host}:${port}"
      return 0
    fi
    sleep 0.5
  done
  echo "start: FATAL ${name} did not listen on ${host}:${port}" >&2
  return 1
}

echo "start: launching PicoLimbo on ${MC_PORT}"
(cd "$LIMBO_DIR" && "$ROOT/bin/pico_limbo") &
LIMBO_PID=$!
wait_port 127.0.0.1 "$MC_PORT" "PicoLimbo" 60

echo "start: launching ECraftXProxy on 0.0.0.0:${PUBLIC_PORT}, advertised ${ADVERTISED_IP}"
/app/bin/ecraftxproxy -c /tmp/ecraftxproxy.toml &
PROXY_PID=$!
wait_port 127.0.0.1 "$PUBLIC_PORT" "ECraftXProxy"

cleanup() {
  kill "$PROXY_PID" "$LIMBO_PID" 2>/dev/null || true
}
trap cleanup EXIT

wait -n "$PROXY_PID" "$LIMBO_PID"
echo "start: a child process exited" >&2
exit 1
