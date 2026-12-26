#!/usr/bin/env bash
# Render redirect test: WSS -> ECraftXProxy -> Cuberite lobby.
# Lobby Connect bagel makes the proxy send an Eagler redirect to wss://bagelsmp.com.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
DATA_DIR="${DATA_DIR:-/tmp/cuberite}"
MC_PORT="${MC_PORT:-25565}"
PUBLIC_PORT="${PORT:-10000}"
ADVERTISED_NAME="${ADVERTISED_NAME:-Bagel redirect test}"

if [[ -n "${RENDER_EXTERNAL_HOSTNAME:-}" ]]; then
  ADVERTISED_IP="wss://${RENDER_EXTERNAL_HOSTNAME}"
else
  ADVERTISED_IP="${ADVERTISED_IP:-ws://127.0.0.1:${PUBLIC_PORT}}"
fi

rm -rf "$DATA_DIR"
mkdir -p "$DATA_DIR" "$DATA_DIR/logs"

cp -f "$ROOT/bin/Cuberite" "$DATA_DIR/Cuberite"
chmod +x "$DATA_DIR/Cuberite"
for d in Protocol Plugins Prefabs; do
  cp -a "$ROOT/$d" "$DATA_DIR/$d"
done
mkdir -p "$DATA_DIR/Plugins/BagelRedirect"
cp -a "$ROOT/Plugins/BagelRedirect/." "$DATA_DIR/Plugins/BagelRedirect/"
test -f "$DATA_DIR/Plugins/BagelRedirect/main.lua"
for f in items.ini monsters.ini crafting.txt furnace.txt brewing.txt favicon.png; do
  if [[ -f "$ROOT/$f" ]]; then
    cp -f "$ROOT/$f" "$DATA_DIR/$f"
  fi
done

cp -f "$ROOT/config/settings.ini" "$DATA_DIR/settings.ini"
sed -i "s/^Ports=.*/Ports=${MC_PORT}/" "$DATA_DIR/settings.ini"
cp -f "$ROOT/config/motd.txt" "$DATA_DIR/motd.txt"

cat > "$DATA_DIR/webadmin.ini" <<EOF
[WebAdmin]
Ports=18080
Enabled=0
EOF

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
welcome_message = "Right-click Bagel or type /bagel to test redirect."
min_protocol = 47
max_protocol = 340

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

cd "$DATA_DIR"
echo "start: launching Cuberite lobby on ${MC_PORT}"
tail -f /dev/null | ./Cuberite &
CUBERITE_PID=$!
wait_port 127.0.0.1 "$MC_PORT" "Cuberite" 180

echo "start: launching ECraftXProxy on 0.0.0.0:${PUBLIC_PORT}, advertised ${ADVERTISED_IP}"
/app/bin/ecraftxproxy -c /tmp/ecraftxproxy.toml &
PROXY_PID=$!
wait_port 127.0.0.1 "$PUBLIC_PORT" "ECraftXProxy"

cleanup() {
  kill "$PROXY_PID" "$CUBERITE_PID" 2>/dev/null || true
}
trap cleanup EXIT

wait -n "$PROXY_PID" "$CUBERITE_PID"
echo "start: a child process exited" >&2
exit 1
