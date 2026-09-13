#!/usr/bin/env bash
set -euo pipefail

# Deploy this static site to an Nginx + Certbot Docker proxy on a VPS.
# All infrastructure-specific values are supplied at runtime; none belong in Git.

SSH_TARGET="${SSH_TARGET:-}"
DOMAIN="${DOMAIN:-}"
REMOTE_NGINX_ROOT="${REMOTE_NGINX_ROOT:-}"
REMOTE_SITE_DIR="${REMOTE_SITE_DIR:-}"
REMOTE_CONF_DIR="${REMOTE_CONF_DIR:-}"
CONTAINER_WEBROOT="${CONTAINER_WEBROOT:-/var/www/certbot}"
CONTAINER_SITE_DIR="${CONTAINER_SITE_DIR:-}"
NGINX_CONTAINER="${NGINX_CONTAINER:-nginx-proxy}"
COMPOSE_FILE="${COMPOSE_FILE:-}"
CERTBOT_MODE="${CERTBOT_MODE:-docker}"
NGINX_RELOAD_MODE="${NGINX_RELOAD_MODE:-docker}"
REMOTE_WEBROOT="${REMOTE_WEBROOT:-}"
CERTBOT_EMAIL="${CERTBOT_EMAIL:-}"
SOURCE_DIR="${SOURCE_DIR:-.}"

usage() {
  cat <<'EOF'
Usage:
  SSH_TARGET=user@vps.example \
  DOMAIN=typer.example.com \
  REMOTE_NGINX_ROOT=/opt/nginx-proxy \
  ./deploy_vps.sh

Required environment variables:
  SSH_TARGET           SSH alias or user@host. Never commit this value.
  DOMAIN               Public hostname to serve.
  REMOTE_NGINX_ROOT    Remote directory containing the proxy compose file,
                       conf.d directory, and certbot directory.

Optional environment variables:
  REMOTE_SITE_DIR      Host path for uploaded files.
                       Default: REMOTE_NGINX_ROOT/certbot/www/DOMAIN
  REMOTE_CONF_DIR      Host path for the Nginx conf.d directory.
                       Default: REMOTE_NGINX_ROOT/conf.d
  CONTAINER_WEBROOT    Webroot path inside the Nginx/Certbot containers.
                       Default: /var/www/certbot
  CONTAINER_SITE_DIR   Site root inside the Nginx container.
                       Default: CONTAINER_WEBROOT/DOMAIN
  NGINX_CONTAINER      Nginx container name (default: nginx-proxy)
  COMPOSE_FILE         Remote compose file (default: REMOTE_NGINX_ROOT/docker-compose.yml)
  CERTBOT_MODE         docker (default) or host
  NGINX_RELOAD_MODE    docker (default) or host
  REMOTE_WEBROOT       Host-mode Certbot webroot (default: REMOTE_SITE_DIR)
  CERTBOT_EMAIL        Optional Let's Encrypt renewal email.
  SOURCE_DIR           Local site directory (default: current directory)

The DNS record for DOMAIN must already point to this VPS before running the
certificate phase. The remote SSH user must be able to write the configured
site and Nginx directories and run the selected Docker/Certbot commands.
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

for variable in SSH_TARGET DOMAIN REMOTE_NGINX_ROOT; do
  if [[ -z "${!variable}" ]]; then
    echo "Error: $variable is required."
    echo
    usage
    exit 1
  fi
done

if [[ ! "$DOMAIN" =~ ^[A-Za-z0-9.-]+$ || "$DOMAIN" != *.* || "$DOMAIN" == *..* ]]; then
  echo "Error: DOMAIN must be a valid hostname."
  exit 1
fi

case "$CERTBOT_MODE" in
  docker|host) ;;
  *) echo "Error: CERTBOT_MODE must be docker or host."; exit 1 ;;
esac

case "$NGINX_RELOAD_MODE" in
  docker|host) ;;
  *) echo "Error: NGINX_RELOAD_MODE must be docker or host."; exit 1 ;;
esac

REMOTE_SITE_DIR="${REMOTE_SITE_DIR:-$REMOTE_NGINX_ROOT/certbot/www/$DOMAIN}"
REMOTE_CONF_DIR="${REMOTE_CONF_DIR:-$REMOTE_NGINX_ROOT/conf.d}"
CONTAINER_SITE_DIR="${CONTAINER_SITE_DIR:-$CONTAINER_WEBROOT/$DOMAIN}"
COMPOSE_FILE="${COMPOSE_FILE:-$REMOTE_NGINX_ROOT/docker-compose.yml}"
REMOTE_WEBROOT="${REMOTE_WEBROOT:-$REMOTE_SITE_DIR}"
REMOTE_CONF_PATH="$REMOTE_CONF_DIR/$DOMAIN.conf"

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || { echo "Missing required command: $1"; exit 1; }
}

need_cmd ssh
need_cmd scp
need_cmd rsync

quote() {
  printf "'%s'" "${1//\'/\'\\\'\'}"
}

timestamp="$(date -u +%Y%m%dT%H%M%SZ)"
stage_config="$(mktemp)"
final_config="$(mktemp)"
trap 'rm -f "$stage_config" "$final_config"' EXIT

cat >"$stage_config" <<EOF
server {
    listen 80;
    server_name $DOMAIN;

    location /.well-known/acme-challenge/ {
        root $CONTAINER_WEBROOT;
    }

    location / {
        root $CONTAINER_SITE_DIR;
        index index.html;
        try_files \$uri \$uri/ =404;
    }
}
EOF

cat >"$final_config" <<EOF
server {
    listen 80;
    server_name $DOMAIN;

    location /.well-known/acme-challenge/ {
        root $CONTAINER_WEBROOT;
    }

    location / {
        return 301 https://\$server_name\$request_uri;
    }
}

server {
    listen 443 ssl;
    http2 on;
    server_name $DOMAIN;

    ssl_certificate /etc/letsencrypt/live/$DOMAIN/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/$DOMAIN/privkey.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;

    root $CONTAINER_SITE_DIR;
    index index.html;

    location / {
        try_files \$uri \$uri/ =404;
    }
}
EOF

echo "Uploading site files to $SSH_TARGET:$REMOTE_SITE_DIR"
ssh "$SSH_TARGET" "mkdir -p $(quote "$REMOTE_SITE_DIR") $(quote "$REMOTE_CONF_DIR")"
rsync -az --delete \
  --exclude '.git/' \
  --exclude 'README.md' \
  --exclude '*.sh' \
  "$SOURCE_DIR"/ "$SSH_TARGET:$REMOTE_SITE_DIR/"

echo "Installing temporary HTTP configuration"
ssh "$SSH_TARGET" "if [ -f $(quote "$REMOTE_CONF_PATH") ]; then cp -- $(quote "$REMOTE_CONF_PATH") $(quote "$REMOTE_CONF_PATH.codex-backup-$timestamp"); fi"
scp "$stage_config" "$SSH_TARGET:$REMOTE_CONF_PATH"

reload_nginx() {
  if [[ "$NGINX_RELOAD_MODE" == "docker" ]]; then
    ssh "$SSH_TARGET" "docker exec $(quote "$NGINX_CONTAINER") nginx -t && docker exec $(quote "$NGINX_CONTAINER") nginx -s reload"
  else
    ssh "$SSH_TARGET" "sudo nginx -t && sudo nginx -s reload"
  fi
}

reload_nginx

echo "Requesting Let's Encrypt certificate for $DOMAIN"
if [[ -n "$CERTBOT_EMAIL" ]]; then
  certbot_contact="--email $(quote "$CERTBOT_EMAIL")"
else
  certbot_contact="--register-unsafely-without-email"
fi

if [[ "$CERTBOT_MODE" == "docker" ]]; then
  ssh "$SSH_TARGET" "docker ps --filter 'name=nginx-proxy-certbot-run-' --format '{{.Names}}' | xargs -r docker stop"
  ssh "$SSH_TARGET" "cd $(quote "$REMOTE_NGINX_ROOT") && docker compose -f $(quote "$COMPOSE_FILE") run --rm --entrypoint certbot certbot certonly --webroot -w $(quote "$CONTAINER_WEBROOT") -d $(quote "$DOMAIN") --non-interactive --agree-tos $certbot_contact"
else
  ssh "$SSH_TARGET" "sudo certbot certonly --webroot -w $(quote "$REMOTE_WEBROOT") -d $(quote "$DOMAIN") --non-interactive --agree-tos $certbot_contact"
fi

echo "Installing HTTPS configuration"
scp "$final_config" "$SSH_TARGET:$REMOTE_CONF_PATH"
reload_nginx

echo
echo "Done: https://$DOMAIN"
