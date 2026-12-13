SHELL := /bin/sh

ROOT_DIR := $(abspath ..)
BUILD_DIR ?= $(ROOT_DIR)/build/tests

BASE_IMAGE ?= mini-webs-gateway:ci
STATIC_PROXY_IMAGE ?= mini-webs-gateway-example:local
DEMO_API_IMAGE ?= mini-webs-gateway-demo-api:local
NGINX_IMAGE ?= nginx:stable-alpine
IMAGE_SOURCE ?= https://github.com/iterorganization/mini-webs-gateway

BASE_IMAGE_ARCHIVE ?= $(BUILD_DIR)/mini-webs-gateway.tar
EXAMPLE_IMAGES_ARCHIVE ?= $(BUILD_DIR)/mini-webs-gateway-examples.tar

.PHONY: help build-base build-examples smoke test

help:
	@printf '%s\n' \
		'make -C tests build-base      Build base image, run nginx -t, save image' \
		'make -C tests build-examples Build both child images from the base image' \
		'make -C tests smoke          Run both example HTTP smoke tests' \
		'make -C tests test           Run all stages in sequence'

build-base:
	mkdir -p "$(dir $(BASE_IMAGE_ARCHIVE))"
	docker build \
		--build-arg NGINX_IMAGE=$(NGINX_IMAGE) \
		--label "org.opencontainers.image.source=$(IMAGE_SOURCE)" \
		--tag "$(BASE_IMAGE)" \
		"$(ROOT_DIR)"
	docker run --rm "$(BASE_IMAGE)" nginx -t
	docker save --output "$(BASE_IMAGE_ARCHIVE)" "$(BASE_IMAGE)"

build-examples:
	mkdir -p "$(dir $(EXAMPLE_IMAGES_ARCHIVE))"
	docker load --input "$(BASE_IMAGE_ARCHIVE)"
	docker build \
		--build-arg GATEWAY_IMAGE=$(BASE_IMAGE) \
		--tag "$(STATIC_PROXY_IMAGE)" \
		"$(ROOT_DIR)/examples/static-proxy"
	docker build \
		--build-arg GATEWAY_IMAGE=$(BASE_IMAGE) \
		--tag "$(DEMO_API_IMAGE)" \
		"$(ROOT_DIR)/examples/demo-api"
	docker save --output "$(EXAMPLE_IMAGES_ARCHIVE)" \
		"$(STATIC_PROXY_IMAGE)" "$(DEMO_API_IMAGE)"

smoke:
	docker load --input "$(EXAMPLE_IMAGES_ARCHIVE)"
	bash "$(ROOT_DIR)/tests/smoke-examples.sh"

test:
	$(MAKE) build-base
	$(MAKE) build-examples
	$(MAKE) smoke