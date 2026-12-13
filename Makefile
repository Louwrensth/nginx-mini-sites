SHELL := /bin/sh

BASE_IMAGE ?= mini-webs-gateway:local
NGINX_IMAGE ?= nginx:stable-alpine
NAME ?=
IMAGE ?=
HTTP_PORT ?= 80
HTTPS_PORT ?= 443
TLS_MODE ?= off
ROOT_REDIRECT ?=

export NAME IMAGE HTTP_PORT HTTPS_PORT TLS_MODE ROOT_REDIRECT

.PHONY: help image render install \
	systemd-enable systemd-start systemd-stop systemd-restart systemd-status \
	systemd-disable uninstall

help:
	@printf '%s\n' \
		'Gateway image:' \
		'  make image' \
		'' \
		'Examples:' \
		'  make -C examples/static-proxy up [BASE_IMAGE=...]' \
		'  make -C examples/demo-api up [API_HOST=host API_PORT=port]' \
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