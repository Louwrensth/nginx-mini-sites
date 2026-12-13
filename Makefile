SHELL := /bin/sh

BASE_IMAGE ?= mini-webs-gateway:local
NGINX_IMAGE ?= nginx:stable-alpine
NAME ?=
IMAGE ?=
HTTP_PORT ?= 80
HTTPS_PORT ?= 443
TLS_MODE ?= off
API_HOST ?= host.docker.internal
API_PORT ?= 5000
ROOT_REDIRECT ?=
DEMO_HTTP_PORT ?= 8090
DEMO_HTTPS_PORT ?= 8444
HTTPS_REDIRECT_PORT ?= :$(DEMO_HTTPS_PORT)

export NAME IMAGE HTTP_PORT HTTPS_PORT TLS_MODE API_HOST API_PORT ROOT_REDIRECT \
	DEMO_HTTP_PORT DEMO_HTTPS_PORT HTTPS_REDIRECT_PORT

.PHONY: help image example-up example-up-https example-down demo-api-up \
	demo-api-up-https demo-api-down render install \
	systemd-enable systemd-start systemd-stop systemd-restart systemd-status \
	systemd-disable uninstall

help:
	@printf '%s\n' \
		'Build and example:' \
		'  make image' \
		'  make example-up [BASE_IMAGE=...]' \
		'  make example-up-https' \
		'  make example-down' \
		'  make demo-api-up [API_HOST=host API_PORT=port]' \
		'  make demo-api-up-https' \
		'  make demo-api-down' \
		'' \
		'Named systemd deployment:' \
		'  make render NAME=site IMAGE=registry/site:tag' \
		'  sudo make install NAME=site IMAGE=registry/site:tag [HTTP_PORT=80 TLS_MODE=off]' \
		'  sudo make systemd-enable systemd-start NAME=site' \
		'  sudo make systemd-status NAME=site' \
		'  sudo make systemd-stop systemd-disable NAME=site' \
		'  sudo make uninstall NAME=site'

image:
	docker build --build-arg NGINX_IMAGE=$(NGINX_IMAGE) -t $(BASE_IMAGE) .

example-up: image
	GATEWAY_IMAGE=$(BASE_IMAGE) docker compose -f examples/static-proxy/compose.yaml up -d --build

example-up-https: image
	GATEWAY_IMAGE=$(BASE_IMAGE) TLS_MODE=self-signed docker compose \
		-f examples/static-proxy/compose.yaml -f examples/static-proxy/compose.https.yaml up -d --build

example-down:
	docker compose -f examples/static-proxy/compose.yaml -f examples/static-proxy/compose.https.yaml down

demo-api-up: image
	GATEWAY_IMAGE=$(BASE_IMAGE) docker compose -f examples/demo-api/compose.yaml up -d --build

demo-api-up-https: image
	GATEWAY_IMAGE=$(BASE_IMAGE) docker compose \
		-f examples/demo-api/compose.yaml -f examples/demo-api/compose.https.yaml up -d --build

demo-api-down:
	docker compose -f examples/demo-api/compose.yaml -f examples/demo-api/compose.https.yaml down

render:
	sh deploy/install.sh render

install:
	sh deploy/install.sh install

systemd-enable:
	systemctl enable $(NAME).service

systemd-start:
	systemctl start $(NAME).service

systemd-stop:
	systemctl stop $(NAME).service

systemd-restart:
	systemctl restart $(NAME).service

systemd-status:
	systemctl status --no-pager $(NAME).service

systemd-disable:
	systemctl disable $(NAME).service

uninstall:
	sh deploy/install.sh uninstall