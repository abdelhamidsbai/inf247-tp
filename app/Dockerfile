FROM nginx:1.28.0-alpine

ARG CATALOGUE_VERSION=1
COPY index.html /usr/share/nginx/html/index.html
RUN case "$CATALOGUE_VERSION" in \
      1) ;; \
      2) sed -i 's/Édition 1 · Boutique/Édition 2 · Sélection des fêtes/' /usr/share/nginx/html/index.html ;; \
      *) printf 'Version du catalogue inconnue : %s\n' "$CATALOGUE_VERSION" >&2; exit 1 ;; \
    esac
