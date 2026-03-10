# Poppy Typer

Static typing trainer website for kids.

## Deploy To AWS (S3 + CloudFront + Route53)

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
