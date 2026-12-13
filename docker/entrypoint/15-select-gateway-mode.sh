#!/bin/sh
set -eu

TLS_MODE=${TLS_MODE:-off}
TLS_DIR=${TLS_DIR:-/etc/nginx/tls}
TLS_CERT_FILE=${TLS_CERT_FILE:-$TLS_DIR/server.crt}
TLS_KEY_FILE=${TLS_KEY_FILE:-$TLS_DIR/server.key}
ROOT_REDIRECT=${ROOT_REDIRECT:-}
TEMPLATE_DIR=/etc/nginx/gateway-templates
TEMPLATE_OUTPUT=/etc/nginx/templates/default.conf.template

case "$ROOT_REDIRECT" in
	"") ;;
	/*|http://*|https://*) ;;
	*) echo "ROOT_REDIRECT must be a path or an http(s) URL" >&2; exit 1 ;;
esac
case "$ROOT_REDIRECT" in
	//*|*[!A-Za-z0-9._~:/?#@%\&=+-]*)
		echo "ROOT_REDIRECT contains unsupported characters" >&2
		exit 1
		;;
esac

case "$TLS_MODE" in
	off)
		TEMPLATE="$TEMPLATE_DIR/http-only.conf.tmpl"
		;;
	self-signed)
		mkdir -p "$(dirname "$TLS_CERT_FILE")" "$(dirname "$TLS_KEY_FILE")"
		if [ ! -e "$TLS_CERT_FILE" ] && [ ! -e "$TLS_KEY_FILE" ]; then
			openssl req -x509 -nodes -days "${TLS_CERT_DAYS:-825}" \
				-newkey rsa:2048 \
				-subj "${TLS_SUBJECT:-/CN=localhost}" \
				-addext "subjectAltName=${TLS_SAN:-DNS:localhost,IP:127.0.0.1}" \
				-keyout "$TLS_KEY_FILE" -out "$TLS_CERT_FILE"
		elif [ ! -r "$TLS_CERT_FILE" ] || [ ! -r "$TLS_KEY_FILE" ]; then
			echo "TLS_MODE=self-signed requires both certificate and key, or neither" >&2
			exit 1
		fi
		chmod 0600 "$TLS_KEY_FILE"
		chmod 0644 "$TLS_CERT_FILE"
		TEMPLATE="$TEMPLATE_DIR/https-redirect.conf.tmpl"
		;;
	mounted)
		if [ ! -r "$TLS_CERT_FILE" ] || [ ! -r "$TLS_KEY_FILE" ]; then
			echo "TLS_MODE=mounted requires readable TLS_CERT_FILE and TLS_KEY_FILE" >&2
			exit 1
		fi
		TEMPLATE="$TEMPLATE_DIR/https-redirect.conf.tmpl"
		;;
	*)
		echo "Unsupported TLS_MODE '$TLS_MODE' (expected off, self-signed, or mounted)" >&2
		exit 1
		;;
esac

cp "$TEMPLATE" "$TEMPLATE_OUTPUT"