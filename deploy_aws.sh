#!/usr/bin/env bash
set -euo pipefail

PROFILE="${AWS_PROFILE:-default}"
DOMAIN="${DOMAIN:-}"
HOSTED_ZONE_DOMAIN="${HOSTED_ZONE_DOMAIN:-}"
BUCKET_NAME="${BUCKET_NAME:-$DOMAIN}"
SOURCE_DIR="${SOURCE_DIR:-.}"

DEFAULT_REGION="$(aws configure get region --profile "$PROFILE" || true)"
BUCKET_REGION="${BUCKET_REGION:-${DEFAULT_REGION:-eu-west-3}}"
CERT_REGION="us-east-1"
# Route53 hosted zone ID used by all CloudFront distributions.
CLOUDFRONT_HOSTED_ZONE_ID="Z2FDTNDATAQYW2"

usage() {
  cat <<'EOF'
Usage:
  DOMAIN=<site-domain> ./deploy_aws.sh

Environment variables:
  AWS_PROFILE          AWS CLI profile to use (default: default)
  DOMAIN               REQUIRED. FQDN to publish (example: typer.example.com)
  HOSTED_ZONE_DOMAIN   Route53 hosted zone name (optional)
                       Default: parent zone inferred from DOMAIN
                       Example for DOMAIN=typer.example.com -> example.com
  BUCKET_NAME          S3 bucket name (default: DOMAIN)
  SOURCE_DIR           Folder to upload (default: .)
  BUCKET_REGION        S3 bucket region (default: profile region, fallback eu-west-3)

Example:
  AWS_PROFILE=work DOMAIN=typer.example.com ./deploy_aws.sh
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

if [[ -z "$DOMAIN" ]]; then
  echo "Error: DOMAIN is required."
  echo
  usage
  exit 1
fi

if [[ "$DOMAIN" == *","* ]]; then
  echo "Error: DOMAIN contains a comma. Use a valid name, for example: typer.example.com"
  exit 1
fi

if [[ "$DOMAIN" != *.* ]]; then
  echo "Error: DOMAIN must be a full domain name, for example: typer.example.com"
  exit 1
fi

if [[ -z "$HOSTED_ZONE_DOMAIN" ]]; then
  parent_zone="${DOMAIN#*.}"
  if [[ "$parent_zone" == "$DOMAIN" ]]; then
    HOSTED_ZONE_DOMAIN="$DOMAIN"
  else
    HOSTED_ZONE_DOMAIN="$parent_zone"
  fi
fi

# Recompute BUCKET_NAME after DOMAIN validation in case it was empty at startup.
BUCKET_NAME="${BUCKET_NAME:-$DOMAIN}"

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing required command: $1"
    exit 1
  fi
}

need_cmd aws

echo "Using profile: $PROFILE"
echo "Domain: $DOMAIN"
echo "Hosted zone domain: $HOSTED_ZONE_DOMAIN"
echo "Bucket: $BUCKET_NAME"
echo "Bucket region: $BUCKET_REGION"

aws sts get-caller-identity --profile "$PROFILE" >/dev/null

echo "[1/8] Ensure S3 bucket exists"
if aws s3api head-bucket --bucket "$BUCKET_NAME" --profile "$PROFILE" >/dev/null 2>&1; then
  echo "Bucket already exists: $BUCKET_NAME"
else
  if [[ "$BUCKET_REGION" == "us-east-1" ]]; then
    aws s3api create-bucket \
      --bucket "$BUCKET_NAME" \
      --profile "$PROFILE"
  else
    aws s3api create-bucket \
      --bucket "$BUCKET_NAME" \
      --region "$BUCKET_REGION" \
      --create-bucket-configuration "LocationConstraint=$BUCKET_REGION" \
      --profile "$PROFILE"
  fi
  echo "Bucket created: $BUCKET_NAME"
fi

aws s3api put-public-access-block \
  --bucket "$BUCKET_NAME" \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true \
  --profile "$PROFILE"

echo "[2/8] Upload site files to S3"
aws s3 sync "$SOURCE_DIR" "s3://$BUCKET_NAME" \
  --delete \
  --exclude ".git/*" \
  --exclude ".github/*" \
  --exclude "*.sh" \
  --profile "$PROFILE"

echo "[3/8] Find Route53 hosted zone"
HOSTED_ZONE_ID="$(aws route53 list-hosted-zones-by-name \
  --dns-name "$HOSTED_ZONE_DOMAIN" \
  --profile "$PROFILE" \
  --query "HostedZones[?Name=='${HOSTED_ZONE_DOMAIN}.'] | [0].Id" \
  --output text | sed 's|/hostedzone/||')"

if [[ -z "$HOSTED_ZONE_ID" || "$HOSTED_ZONE_ID" == "None" ]]; then
  echo "Hosted zone not found for ${HOSTED_ZONE_DOMAIN}."
  echo "Create it first, then re-run this script."
  exit 1
fi

echo "Hosted zone id: $HOSTED_ZONE_ID"

echo "[4/8] Ensure ACM certificate exists in us-east-1"
CERT_ARN="$(aws acm list-certificates \
  --region "$CERT_REGION" \
  --profile "$PROFILE" \
  --query "CertificateSummaryList[?DomainName=='$DOMAIN'] | [0].CertificateArn" \
  --output text)"

if [[ -z "$CERT_ARN" || "$CERT_ARN" == "None" ]]; then
  CERT_ARN="$(aws acm request-certificate \
    --domain-name "$DOMAIN" \
    --validation-method DNS \
    --region "$CERT_REGION" \
    --profile "$PROFILE" \
    --query CertificateArn \
    --output text)"
  echo "Requested new certificate: $CERT_ARN"
else
  echo "Using existing certificate: $CERT_ARN"
fi

echo "[5/8] Upsert DNS validation record for certificate"
VALIDATION_NAME=""
VALIDATION_TYPE=""
VALIDATION_VALUE=""
for i in {1..20}; do
  VALIDATION_NAME="$(aws acm describe-certificate \
    --certificate-arn "$CERT_ARN" \
    --region "$CERT_REGION" \
    --profile "$PROFILE" \
    --query "Certificate.DomainValidationOptions[0].ResourceRecord.Name" \
    --output text)"
  VALIDATION_TYPE="$(aws acm describe-certificate \
    --certificate-arn "$CERT_ARN" \
    --region "$CERT_REGION" \
    --profile "$PROFILE" \
    --query "Certificate.DomainValidationOptions[0].ResourceRecord.Type" \
    --output text)"
  VALIDATION_VALUE="$(aws acm describe-certificate \
    --certificate-arn "$CERT_ARN" \
    --region "$CERT_REGION" \
    --profile "$PROFILE" \
    --query "Certificate.DomainValidationOptions[0].ResourceRecord.Value" \
    --output text)"

  if [[ "$VALIDATION_NAME" != "None" && "$VALIDATION_TYPE" != "None" && "$VALIDATION_VALUE" != "None" ]]; then
    break
  fi
  sleep 3
done

if [[ "$VALIDATION_NAME" == "None" || "$VALIDATION_TYPE" == "None" || "$VALIDATION_VALUE" == "None" ]]; then
  echo "Could not retrieve ACM validation record."
  exit 1
fi

CHANGE_BATCH_FILE="$(mktemp)"
cat > "$CHANGE_BATCH_FILE" <<EOF
{
  "Comment": "ACM validation for $DOMAIN",
  "Changes": [
    {
      "Action": "UPSERT",
      "ResourceRecordSet": {
        "Name": "$VALIDATION_NAME",
        "Type": "$VALIDATION_TYPE",
        "TTL": 300,
        "ResourceRecords": [
          { "Value": "$VALIDATION_VALUE" }
        ]
      }
    }
  ]
}
EOF

aws route53 change-resource-record-sets \
  --hosted-zone-id "$HOSTED_ZONE_ID" \
  --change-batch "file://$CHANGE_BATCH_FILE" \
  --profile "$PROFILE" >/dev/null

rm -f "$CHANGE_BATCH_FILE"

echo "Waiting for certificate to be ISSUED (can take a few minutes)..."
aws acm wait certificate-validated \
  --certificate-arn "$CERT_ARN" \
  --region "$CERT_REGION" \
  --profile "$PROFILE"

echo "[6/8] Ensure CloudFront OAC exists"
OAC_NAME="${DOMAIN}-oac"
OAC_ID="$(aws cloudfront list-origin-access-controls \
  --profile "$PROFILE" \
  --query "OriginAccessControlList.Items[?Name=='$OAC_NAME'] | [0].Id" \
  --output text)"

if [[ -z "$OAC_ID" || "$OAC_ID" == "None" ]]; then
  OAC_ID="$(aws cloudfront create-origin-access-control \
    --origin-access-control-config "Name=$OAC_NAME,Description=OAC for $DOMAIN,SigningProtocol=sigv4,SigningBehavior=always,OriginAccessControlOriginType=s3" \
    --profile "$PROFILE" \
    --query "OriginAccessControl.Id" \
    --output text)"
  echo "Created OAC: $OAC_ID"
else
  echo "Using existing OAC: $OAC_ID"
fi

echo "[7/8] Ensure CloudFront distribution exists"
DIST_ID="$(aws cloudfront list-distributions \
  --profile "$PROFILE" \
  --query "DistributionList.Items[?Aliases.Quantity > \`0\` && contains(join(',', Aliases.Items), '$DOMAIN')] | [0].Id" \
  --output text)"

if [[ -z "$DIST_ID" || "$DIST_ID" == "None" ]]; then
  CALLER_REF="deploy-${DOMAIN}-$(date +%s)"
  DIST_CFG_FILE="$(mktemp)"
  cat > "$DIST_CFG_FILE" <<EOF
{
  "CallerReference": "$CALLER_REF",
  "Comment": "Static site for $DOMAIN",
  "Enabled": true,
  "IsIPV6Enabled": true,
  "Aliases": {
    "Quantity": 1,
    "Items": ["$DOMAIN"]
  },
  "Origins": {
    "Quantity": 1,
    "Items": [
      {
        "Id": "s3-$BUCKET_NAME",
        "DomainName": "$BUCKET_NAME.s3.$BUCKET_REGION.amazonaws.com",
        "OriginAccessControlId": "$OAC_ID",
        "S3OriginConfig": {
          "OriginAccessIdentity": ""
        }
      }
    ]
  },
  "DefaultRootObject": "index.html",
  "DefaultCacheBehavior": {
    "TargetOriginId": "s3-$BUCKET_NAME",
    "ViewerProtocolPolicy": "redirect-to-https",
    "AllowedMethods": {
      "Quantity": 2,
      "Items": ["GET", "HEAD"],
      "CachedMethods": {
        "Quantity": 2,
        "Items": ["GET", "HEAD"]
      }
    },
    "Compress": true,
    "CachePolicyId": "658327ea-f89d-4fab-a63d-7e88639e58f6"
  },
  "ViewerCertificate": {
    "ACMCertificateArn": "$CERT_ARN",
    "SSLSupportMethod": "sni-only",
    "MinimumProtocolVersion": "TLSv1.2_2021",
    "CertificateSource": "acm"
  },
  "Restrictions": {
    "GeoRestriction": {
      "RestrictionType": "none",
      "Quantity": 0
    }
  },
  "HttpVersion": "http2",
  "PriceClass": "PriceClass_100"
}
EOF

  DIST_ID="$(aws cloudfront create-distribution \
    --distribution-config "file://$DIST_CFG_FILE" \
    --profile "$PROFILE" \
    --query "Distribution.Id" \
    --output text)"

  rm -f "$DIST_CFG_FILE"
  echo "Created CloudFront distribution: $DIST_ID"
else
  echo "Using existing CloudFront distribution: $DIST_ID"
fi

DIST_DOMAIN="$(aws cloudfront get-distribution \
  --id "$DIST_ID" \
  --profile "$PROFILE" \
  --query "Distribution.DomainName" \
  --output text)"

echo "CloudFront domain: $DIST_DOMAIN"

echo "Apply bucket policy to allow CloudFront read access"
ACCOUNT_ID="$(aws sts get-caller-identity --profile "$PROFILE" --query Account --output text)"
BUCKET_POLICY_FILE="$(mktemp)"
cat > "$BUCKET_POLICY_FILE" <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowCloudFrontServicePrincipalReadOnly",
      "Effect": "Allow",
      "Principal": {
        "Service": "cloudfront.amazonaws.com"
      },
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::$BUCKET_NAME/*",
      "Condition": {
        "StringEquals": {
          "AWS:SourceArn": "arn:aws:cloudfront::$ACCOUNT_ID:distribution/$DIST_ID"
        }
      }
    }
  ]
}
EOF

aws s3api put-bucket-policy \
  --bucket "$BUCKET_NAME" \
  --policy "file://$BUCKET_POLICY_FILE" \
  --profile "$PROFILE"

rm -f "$BUCKET_POLICY_FILE"

echo "Waiting for CloudFront deployment (can take several minutes)..."
aws cloudfront wait distribution-deployed --id "$DIST_ID" --profile "$PROFILE"

echo "[8/8] Upsert Route53 alias record"
ALIAS_BATCH_FILE="$(mktemp)"
cat > "$ALIAS_BATCH_FILE" <<EOF
{
  "Comment": "Alias $DOMAIN to CloudFront",
  "Changes": [
    {
      "Action": "UPSERT",
      "ResourceRecordSet": {
        "Name": "$DOMAIN",
        "Type": "A",
        "AliasTarget": {
          "HostedZoneId": "$CLOUDFRONT_HOSTED_ZONE_ID",
          "DNSName": "$DIST_DOMAIN",
          "EvaluateTargetHealth": false
        }
      }
    },
    {
      "Action": "UPSERT",
      "ResourceRecordSet": {
        "Name": "$DOMAIN",
        "Type": "AAAA",
        "AliasTarget": {
          "HostedZoneId": "$CLOUDFRONT_HOSTED_ZONE_ID",
          "DNSName": "$DIST_DOMAIN",
          "EvaluateTargetHealth": false
        }
      }
    }
  ]
}
EOF

aws route53 change-resource-record-sets \
  --hosted-zone-id "$HOSTED_ZONE_ID" \
  --change-batch "file://$ALIAS_BATCH_FILE" \
  --profile "$PROFILE" >/dev/null

rm -f "$ALIAS_BATCH_FILE"

echo
echo "Done."
echo "Site URL: https://$DOMAIN"
echo "CloudFront URL: https://$DIST_DOMAIN"
echo
echo "Optional re-deploy later (content only):"
echo "  AWS_PROFILE=$PROFILE aws s3 sync $SOURCE_DIR s3://$BUCKET_NAME --delete"
echo "  AWS_PROFILE=$PROFILE aws cloudfront create-invalidation --distribution-id $DIST_ID --paths '/*'"
