ARG GATEWAY_IMAGE=mini-webs-gateway:local
FROM ${GATEWAY_IMAGE}

COPY site/ /usr/share/nginx/html/
COPY nginx/sites/ /etc/nginx/sites-enabled/
COPY nginx/templates/ /etc/nginx/templates/