# Mini Webs Gateway

A small nginx base image for child images that bundle static sites and nginx
location rules. The official nginx entrypoint processes the selected template
before starting nginx. Child images can be tweaked at runtime by mounting
replacement site files or location configs.

## Build and try the example

Build the base image and start the static-proxy example plus its private backend:

```sh
make example-up
```

Open `http://localhost:8080/`; `/` redirects to `/demo/`, and `/api/` is
proxied to the example backend. To run with self-signed HTTPS, including an
HTTP-to-HTTPS redirect:

```sh
make example-up-https
```

The example listens on port 8443 for HTTPS. The browser will warn because the
certificate is self-signed; HTTP redirects to the published HTTPS port. Stop
either example with `make example-down`.

## Child images

Build a site image from the shared image published by this repository:

```dockerfile
ARG GATEWAY_IMAGE=ghcr.io/iterorganization/mini-webs-gateway:VERSION
FROM ${GATEWAY_IMAGE}

COPY site/ /usr/share/nginx/html/
COPY nginx/sites/ /etc/nginx/sites-enabled/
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
servers.

Set `ROOT_REDIRECT` to a path such as `/dashboard/` or an absolute HTTP(S) URL
to redirect `/`. Leave it empty to serve the root site's `index.html`.

For quick live edits, mount replacement directories at
`/usr/share/nginx/html` and `/etc/nginx/sites-enabled`. A mounted config
directory must contain at least one `*.conf` file. Restart the named service
after changing nginx configuration so nginx validates and reloads it.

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
template and creates `/etc/mini-webs-gateway/itpea-landing.env` only if it does
not already exist. Review that env file, then enable and start the service:

```sh
sudo make systemd-enable systemd-start NAME=itpea-landing
```

Use `TLS_MODE=mounted` and set `TLS_HOST_DIR` in the env file for an existing
certificate pair. Set `TLS_CERT_NAME` and `TLS_KEY_NAME` if the filenames are
not `server.crt` and `server.key`. `HTTP_PORT`, `HTTPS_PORT`, `ROOT_REDIRECT`,
`SITE_ROOT_DIR`, and `SITE_CONFIG_DIR` are also configurable there.

`make render NAME=... IMAGE=...` writes a reviewable unit and env file under
`build/` without installing them. Re-running `make install` updates the unit
but preserves the existing env file. `make uninstall NAME=...` disables the
service and removes its unit and env file; it deliberately retains TLS data.