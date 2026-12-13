#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SMOKE_TMP_DIR=${RUNNER_TEMP:-${TMPDIR:-/tmp}}
backend_pid=

cleanup() {
	 docker compose --project-name static-proxy-smoke \
		-f "$ROOT_DIR/examples/static-proxy/compose.yaml" down --remove-orphans || true
	 docker compose --project-name demo-api-smoke \
		-f "$ROOT_DIR/examples/demo-api/compose.yaml" down --remove-orphans || true
	if [[ -n "$backend_pid" ]]; then
		kill "$backend_pid" 2>/dev/null || true
	fi
}
trap cleanup EXIT

wait_for_url() {
	local url=$1
	for attempt in $(seq 1 30); do
		if curl --fail --silent "$url" >/dev/null; then
			return 0
		fi
		sleep 1
	done
	echo "Timed out waiting for $url" >&2
	return 1
}

GATEWAY_IMAGE=mini-webs-gateway:ci ROOT_REDIRECT=/demo/ docker compose \
	--project-name static-proxy-smoke \
	-f "$ROOT_DIR/examples/static-proxy/compose.yaml" up --detach --no-build
wait_for_url http://127.0.0.1:8080/demo/
root_redirect=$(curl --silent --show-error --output /dev/null \
	--write-out '%{redirect_url}' http://127.0.0.1:8080/)
[[ "$root_redirect" == "http://127.0.0.1:8080/demo/" ]]
response=$(curl --fail --silent http://127.0.0.1:8080/demo/)
[[ "$response" == *"Demo site"* ]]
response=$(curl --fail --silent http://127.0.0.1:8080/api/)
[[ "$response" == *"Response from the example backend."* ]]

python3 -m http.server 5000 --bind 0.0.0.0 \
	--directory "$ROOT_DIR/examples/demo-api/backend" \
	>"$SMOKE_TMP_DIR/demo-api-backend.log" 2>&1 &
backend_pid=$!
wait_for_url http://127.0.0.1:5000/

GATEWAY_IMAGE=mini-webs-gateway:ci \
API_HOST=host.docker.internal \
API_PORT=5000 \
ROOT_REDIRECT=/demo-dashboard/ \
	docker compose --project-name demo-api-smoke \
		-f "$ROOT_DIR/examples/demo-api/compose.yaml" up --detach --no-build
wait_for_url http://127.0.0.1:8090/demo-dashboard/
root_redirect=$(curl --silent --show-error --output /dev/null \
	--write-out '%{redirect_url}' http://127.0.0.1:8090/)
[[ "$root_redirect" == "http://127.0.0.1:8090/demo-dashboard/" ]]
response=$(curl --fail --silent http://127.0.0.1:8090/demo-dashboard/)
[[ "$response" == *"Demo API dashboard"* ]]
response=$(curl --fail --silent http://127.0.0.1:8090/demo-api/)
[[ "$response" == *"Response from the example backend."* ]]