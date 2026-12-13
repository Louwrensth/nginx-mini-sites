#!/bin/sh
set -eu

action=${1:-install}
: "${NAME:?Set NAME to the deployment name}"
if [ "$action" != uninstall ]; then
	: "${IMAGE:?Set IMAGE to the child image reference}"
	case "$IMAGE" in
		*[!A-Za-z0-9._:/@+-]*) echo "Invalid image reference '$IMAGE'" >&2; exit 2 ;;
	esac
fi

case "$NAME" in
	*[!A-Za-z0-9_.-]*|[-_.]*|*.) echo "Invalid deployment name '$NAME'" >&2; exit 2 ;;
esac

HTTP_PORT=${HTTP_PORT:-80}
HTTPS_PORT=${HTTPS_PORT:-443}
TLS_MODE=${TLS_MODE:-off}
API_HOST=${API_HOST:-host.docker.internal}
API_PORT=${API_PORT:-5000}
ROOT_REDIRECT=${ROOT_REDIRECT:-}

for port in "$HTTP_PORT" "$HTTPS_PORT"; do
	case "$port" in
		''|*[!0-9]*) echo "Ports must be numeric" >&2; exit 2 ;;
	esac
done

case "$TLS_MODE" in
	off|self-signed|mounted) ;;
	*) echo "TLS_MODE must be off, self-signed, or mounted" >&2; exit 2 ;;
esac
case "$API_HOST" in
	''|*[!A-Za-z0-9._:\[\]-]*) echo "API_HOST must be a hostname or IP address" >&2; exit 2 ;;
esac
case "$API_PORT" in
	''|*[!0-9]*) echo "API_PORT must be numeric" >&2; exit 2 ;;
esac
case "$ROOT_REDIRECT" in
	"") ;;
	/*|http://*|https://*) ;;
	*) echo "ROOT_REDIRECT must be a path or an http(s) URL" >&2; exit 2 ;;
esac
case "$ROOT_REDIRECT" in
	//*|*[!A-Za-z0-9._~:/?#@%\&=+-]*) echo "ROOT_REDIRECT contains unsupported characters" >&2; exit 2 ;;
esac

escape_sed() {
	printf '%s' "$1" | sed 's/[\\&|]/\\&/g'
}

render_unit() {
	sed "s|@NAME@|$(escape_sed "$NAME")|g" deploy/mini-webs-gateway.service.template
}

render_env() {
	sed \
		-e "s|@NAME@|$(escape_sed "$NAME")|g" \
		-e "s|@IMAGE@|$(escape_sed "$IMAGE")|g" \
		-e "s|@HTTP_PORT@|$HTTP_PORT|g" \
		-e "s|@HTTPS_PORT@|$HTTPS_PORT|g" \
		-e "s|@TLS_MODE@|$TLS_MODE|g" \
		-e "s|@API_HOST@|$(escape_sed "$API_HOST")|g" \
		-e "s|@API_PORT@|$API_PORT|g" \
		-e "s|@ROOT_REDIRECT@|$(escape_sed "$ROOT_REDIRECT")|g" \
		deploy/deployment.env.template
}

case "$action" in
	render)
	mkdir -p "build/systemd" "build/env"
	render_unit > "build/systemd/$NAME.service"
	render_env > "build/env/$NAME.env"
	printf 'Rendered build/systemd/%s.service and build/env/%s.env\n' "$NAME" "$NAME"
	;;
	install)
	if [ "$(id -u)" -ne 0 ] && [ -z "${DESTDIR:-}" ]; then
		echo "Install as root (for example: sudo make install NAME=... IMAGE=...)" >&2
		exit 1
	fi
	unit_dir=${DESTDIR:-}/etc/systemd/system
	config_dir=${DESTDIR:-}/etc/mini-webs-gateway
	lib_dir=${DESTDIR:-}/usr/local/lib/mini-webs-gateway
	state_dir=${DESTDIR:-}/var/lib/mini-webs-gateway/$NAME/tls
	install -d -m 0755 "$unit_dir" "$config_dir" "$lib_dir"
	install -m 0755 deploy/gatewayctl "$lib_dir/gatewayctl"
	unit_tmp=$(mktemp)
	render_unit > "$unit_tmp"
	install -m 0644 "$unit_tmp" "$unit_dir/$NAME.service"
	rm -f "$unit_tmp"
	if [ ! -e "$config_dir/$NAME.env" ]; then
		env_tmp=$(mktemp)
		render_env > "$env_tmp"
		install -m 0640 "$env_tmp" "$config_dir/$NAME.env"
		rm -f "$env_tmp"
	fi
	if [ "$TLS_MODE" = self-signed ]; then
		install -d -m 0700 "$state_dir"
	fi
	if [ -z "${DESTDIR:-}" ]; then
		systemctl daemon-reload
	fi
	printf 'Installed %s.service. Review %s/%s.env before enabling it.\n' "$NAME" "$config_dir" "$NAME"
	;;
	uninstall)
	if [ "$(id -u)" -ne 0 ] && [ -z "${DESTDIR:-}" ]; then
		echo "Uninstall as root" >&2
		exit 1
	fi
	if [ -z "${DESTDIR:-}" ]; then
		systemctl disable --now "$NAME.service" 2>/dev/null || true
	fi
	rm -f "${DESTDIR:-}/etc/systemd/system/$NAME.service" "${DESTDIR:-}/etc/mini-webs-gateway/$NAME.env"
	if [ -z "${DESTDIR:-}" ]; then
		systemctl daemon-reload
	fi
	printf 'Removed %s.service and its env file. TLS data was retained.\n' "$NAME"
	;;
	*) echo "Usage: install.sh {render|install|uninstall}" >&2; exit 2 ;;
esac