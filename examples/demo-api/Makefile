SHELL := /bin/sh

BASE_IMAGE ?= mini-webs-gateway:local
NGINX_IMAGE ?= nginx:stable-alpine
API_HOST ?= host.docker.internal
API_PORT ?= 5000
ROOT_REDIRECT ?= /demo-dashboard/
DEMO_HTTP_PORT ?= 8090
DEMO_HTTPS_PORT ?= 8444
HTTPS_REDIRECT_PORT ?= :$(DEMO_HTTPS_PORT)

export API_HOST API_PORT ROOT_REDIRECT DEMO_HTTP_PORT DEMO_HTTPS_PORT HTTPS_REDIRECT_PORT

.PHONY: help base-image up up-https down

help:
	@printf '%s\n' \
		'make up       Build the gateway image and start this example over HTTP' \
		'make up-https Start this example with self-signed HTTPS' \
		'make down     Stop this example'

base-image:
	$(MAKE) -C ../.. image BASE_IMAGE=$(BASE_IMAGE) NGINX_IMAGE=$(NGINX_IMAGE)

up: base-image
	GATEWAY_IMAGE=$(BASE_IMAGE) docker compose -f compose.yaml up --detach --build

up-https: base-image
	GATEWAY_IMAGE=$(BASE_IMAGE) TLS_MODE=self-signed docker compose \
		-f compose.yaml -f compose.https.yaml up --detach --build

down:
	docker compose -f compose.yaml -f compose.https.yaml down