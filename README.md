# Poppy Typer

Static typing trainer website for kids. The hosted demo is available at [typer.lucien.corsica](https://typer.lucien.corsica).

## Deploy to a VPS

`deploy_vps.sh` deploys the static files to an Nginx + Certbot Docker proxy on a VPS, requests a Let’s Encrypt certificate, and enables HTTPS. It is intentionally configured only through environment variables so this public repository contains no SSH target, IP address, password, token, or private key.

### Prerequisites

- DNS for the chosen hostname already points to the VPS.
- An SSH alias or `user@host` target with write access to the configured site and Nginx directories.
- `ssh`, `scp`, and `rsync` locally.
- An Nginx + Certbot Docker Compose proxy exposing ports 80 and 443.

### Basic usage

```bash
chmod +x deploy_vps.sh
SSH_TARGET=user@your-vps.example \
DOMAIN=typer.example.com \
REMOTE_NGINX_ROOT=/opt/nginx-proxy \
CERTBOT_EMAIL=you@example.com \
./deploy_vps.sh
```

The script keeps infrastructure-specific values outside Git. Use `./deploy_vps.sh --help` for path and host-mode options.

## Deploy to AWS (S3 + CloudFront + Route53)

This repository includes `deploy_aws.sh` to provision and publish the site with:

- S3 bucket for assets
- ACM certificate in `us-east-1`
- CloudFront distribution with OAC
- Route53 alias records (`A` + `AAAA`)

### Prerequisites

- AWS CLI configured
- An AWS profile with permissions for S3, CloudFront, ACM, and Route53
- A Route53 hosted zone already created for your domain

### Basic usage

```bash
chmod +x deploy_aws.sh
AWS_PROFILE=your-profile DOMAIN=typer.example.com ./deploy_aws.sh
```

### Optional environment variables

```bash
HOSTED_ZONE_DOMAIN=example.com
BUCKET_NAME=typer.example.com
SOURCE_DIR=.
BUCKET_REGION=eu-west-3
```

If `HOSTED_ZONE_DOMAIN` is not set, the script infers it from `DOMAIN`.
For example, `DOMAIN=typer.example.com` infers `HOSTED_ZONE_DOMAIN=example.com`.

### Show help

```bash
./deploy_aws.sh --help
```
