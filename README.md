# Mini Webs Gateway
A reusable nginx gateway for serving static sites and routing requests to backend services.

## Build and try the example

Start the static-proxy example and its private backend:

```sh
make -C examples/static-proxy up
```

Run the full local Docker build and smoke-test sequence:

```sh
make -C tests test
```

Requires Docker Engine with Compose v2, Python 3, curl, and Bash. The test builds
the base, validates nginx, builds both child images, and checks their redirects,
pages, and proxy responses.

Open `http://localhost:8080/`; `/` redirects to `/demo/`, and `/api/` is
proxied to the example backend. To run with self-signed HTTPS, including an
HTTP-to-HTTPS redirect:

```sh
make -C examples/static-proxy up-https
```

The example listens on port 8443 for HTTPS. The browser will warn because the
certificate is self-signed; HTTP redirects to the published HTTPS port. Stop
it with `make -C examples/static-proxy down`.

## Demo API child image

This child image serves a static dashboard at `/demo-dashboard/` and proxies
the public `/demo-api/` prefix to an existing backend. Its nginx template
defines `upstream demo_backend` using `API_HOST` and `API_PORT`; no backend
container is created by this example.

```sh
API_HOST=simdb.internal API_PORT=5000 make -C examples/demo-api up
```

Open `http://localhost:8090/demo-dashboard/`. The page fetches
`/demo-api/` from JavaScript, so the browser only talks to the gateway and the
backend does not need browser-facing CORS configuration. By default the
Compose example uses `host.docker.internal:5000`; set `API_HOST` and `API_PORT`
to the reachable backend endpoint when it is elsewhere. The proxy strips the
`/demo-api/` prefix before forwarding. Use `make -C examples/demo-api up-https`
to enable self-signed HTTPS on port 8444 and redirect HTTP to HTTPS; stop it
with `make -C examples/demo-api down`.

## Creating child images

Build a site image from the shared image published by this repository:

```dockerfile
ARG GATEWAY_IMAGE=ghcr.io/iterorganization/mini-webs-gateway:VERSION
FROM ${GATEWAY_IMAGE}

COPY site/ /usr/share/nginx/html/
COPY nginx/sites/ /etc/nginx/sites-enabled/
COPY nginx/templates/ /etc/nginx/templates/
```

The root site is served from `/usr/share/nginx/html/index.html`. Add one nginx
file per site under `/etc/nginx/sites-enabled/`; files are included inside both
the HTTP and HTTPS server blocks. A location can proxy to a service on the
container network, for example:

```nginx
location /api/ {
    proxy_pass http://my-backend:8080/;
    include /etc/nginx/gateway/proxy-headers.conf;
}
```

Add backend-specific nginx directives in that location as needed. Do not add a
second `server` block in a site file; the gateway owns the listeners and TLS
servers. Child templates in `/etc/nginx/templates/*.template` are processed by
the official nginx entrypoint. The base image's envsubst filter accepts
uppercase environment-variable names generically, so child templates can use
their own variables without changing the base image; nginx variables such as
`$host` remain intact.

Set `ROOT_REDIRECT` to a path such as `/dashboard/` or an absolute HTTP(S) URL
to redirect `/`. Leave it empty to serve the root site's `index.html`.

For quick live edits, mount replacement directories at
`/usr/share/nginx/html` and `/etc/nginx/sites-enabled`. A mounted config
directory must contain at least one `*.conf` file. Restart the named service
after changing nginx configuration so nginx validates and reloads it.

## GitHub Actions

CI builds and smoke-tests the examples without publishing them. On pushes to
`main` or version tags, the base image is published to GHCR only after smoke
tests pass.

## HTTP and TLS

`TLS_MODE` controls the listener:

- `off` (default): serve HTTP on port 80 only.
- `self-signed`: generate a certificate on first start in the persistent TLS
  directory; serve HTTPS and redirect HTTP to HTTPS.
- `mounted`: use `server.crt` and `server.key` from the mounted TLS directory
  read-only; serve HTTPS and redirect HTTP to HTTPS.

When publishing HTTPS on a nonstandard host port, the generated systemd runner
includes that port in the HTTP redirect automatically.

For self-signed certificates, set `TLS_SUBJECT` and `TLS_SAN` to match the
deployment hostname/IP. The generated pair is kept in
`/var/lib/mini-webs-gateway/NAME/tls` by the systemd installer and is not
replaced on restart. Self-signed certificates encrypt traffic but are not
trusted by browsers by default.

## Named systemd deployment

Publish a child image, then install one individually named service for it:

```sh
sudo make install \
  NAME=itpea-landing \
  IMAGE=registry.example.org/itpea-landing:1.0 \
  HTTP_PORT=80 \
  TLS_MODE=self-signed
```

The installer renders `/etc/systemd/system/itpea-landing.service` from the
template and creates `/etc/mini-webs-gateway/itpea-landing.env` if it does not
already exist. Systemd loads this file, and the runner also passes it to Docker
with `--env-file`. Add child-specific settings such as upstream hosts and ports
at the bottom of the same file. All its values are visible inside the container,
so do not put secrets there. Use simple, unquoted `NAME=value` entries so both
systemd and Docker parse them consistently. Review the file, then enable and
start the service:

```sh
sudo make systemd-enable systemd-start NAME=itpea-landing
```

Use `TLS_MODE=mounted` and set `TLS_HOST_DIR` in the gateway env file for an
existing certificate pair. Set `TLS_CERT_NAME` and `TLS_KEY_NAME` if the
filenames are not `server.crt` and `server.key`. `HTTP_PORT`, `HTTPS_PORT`,
`ROOT_REDIRECT`, `SITE_ROOT_DIR`, and `SITE_CONFIG_DIR` are gateway settings.

For the demo API image, set `API_HOST` and `API_PORT` in its gateway env file,
along with `ROOT_REDIRECT=/demo-dashboard/`.

`make render NAME=... IMAGE=...` writes a reviewable unit and env file under
`build/` without installing them. Re-running `make install` updates the unit
but preserves the existing env file. `make uninstall NAME=...` disables the
service and removes its unit and env file; it deliberately retains TLS data.