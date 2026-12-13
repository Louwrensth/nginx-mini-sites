SHELL := /bin/sh

BASE_IMAGE ?= mini-webs-gateway:local
NGINX_IMAGE ?= nginx:stable-alpine
HTTP_PORT ?= 8080
HTTPS_PORT ?= 8443

export HTTP_PORT HTTPS_PORT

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
	GATEWAY_IMAGE=$(BASE_IMAGE) TLS_MODE=self-signed \
	HTTPS_REDIRECT_PORT=:$(HTTPS_PORT) docker compose \
		-f compose.yaml -f compose.https.yaml up --detach --build

down:
	docker compose -f compose.yaml -f compose.https.yaml down