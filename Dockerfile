ARG NGINX_IMAGE=nginx:stable-alpine
FROM ${NGINX_IMAGE}

RUN apk add --no-cache openssl

ENV TLS_MODE=off \
	TLS_DIR=/etc/nginx/tls \
	TLS_CERT_FILE=/etc/nginx/tls/server.crt \
	TLS_KEY_FILE=/etc/nginx/tls/server.key \
	ROOT_REDIRECT= \
	HTTPS_REDIRECT_PORT= \
	NGINX_ENVSUBST_FILTER=^(ROOT_REDIRECT|TLS_CERT_FILE|TLS_KEY_FILE|HTTPS_REDIRECT_PORT|API_HOST|API_PORT)$

COPY docker/entrypoint/15-select-gateway-mode.sh /docker-entrypoint.d/15-select-gateway-mode.sh
COPY docker/templates/ /etc/nginx/gateway-templates/
COPY docker/gateway/ /etc/nginx/gateway/
COPY docker/sites/ /etc/nginx/sites-enabled/

RUN chmod 0755 /docker-entrypoint.d/15-select-gateway-mode.sh

EXPOSE 80 443