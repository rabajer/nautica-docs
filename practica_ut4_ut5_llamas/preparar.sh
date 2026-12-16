#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export ALUMNO=llamas
export HTTP_PORT="${HTTP_PORT:-8090}"
export HTTPS_PORT="${HTTPS_PORT:-8453}"
export SFTP_PORT="${SFTP_PORT:-2222}"
mkdir -p ssh-keys nginx/certs nginx/auth logs

if [[ ! -f ssh-keys/deploy_key ]]; then
  echo 'Creando clave SSH. Introduce una passphrase segura cuando se solicite.'
  ssh-keygen -t ed25519 -f ssh-keys/deploy_key -C 'despliegue-llamas'
  chmod 600 ssh-keys/deploy_key
fi
if [[ ! -f nginx/certs/nautica.crt || ! -f nginx/certs/nautica.key ]]; then
  openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
    -keyout nginx/certs/nautica.key -out nginx/certs/nautica.crt \
    -subj '/CN=nautica.local' \
    -addext 'subjectAltName=DNS:nautica.local,DNS:tienda.local'
fi
if [[ ! -f nginx/auth/htpasswd ]]; then
  read -rsp 'Nueva contraseña de laboratorio para admin: ' ADMIN_PASSWORD
  printf '\n'
  read -rsp 'Repite la contraseña: ' ADMIN_PASSWORD_CONFIRM
  printf '\n'
  [[ "$ADMIN_PASSWORD" == "$ADMIN_PASSWORD_CONFIRM" ]] || { echo 'Las contraseñas no coinciden.' >&2; exit 1; }
  printf '%s\n' "$ADMIN_PASSWORD" | openssl passwd -apr1 -stdin | sed 's/^/admin:/' > nginx/auth/htpasswd
  unset ADMIN_PASSWORD ADMIN_PASSWORD_CONFIRM
fi

docker compose up -d
docker compose ps
docker exec web-llamas nginx -t
