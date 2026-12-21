#!/usr/bin/env bash
# Déploie le site sur AWS (CloudFormation + S3 + CloudFront).
#
# Usage :
#   ./deploy.sh                 # met à jour le contenu du site
#   ADMIN_PASSWORD=xxx ./deploy.sh   # premier déploiement ou changement de mot de passe
#
# Variables optionnelles : STACK_NAME, AWS_REGION,
#   DOMAIN_NAME (sans www), CERTIFICATE_ARN (us-east-1), HOSTED_ZONE_ID
# Une variable non fournie garde sa valeur actuelle (mot de passe, domaine...).
set -euo pipefail
cd "$(dirname "$0")"

STACK_NAME="${STACK_NAME:-coxyde-site}"
REGION="${AWS_REGION:-eu-west-1}"

if [[ -z "${ADMIN_PASSWORD:-}" ]] && ! aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" >/dev/null 2>&1; then
  echo "Premier déploiement : définissez ADMIN_PASSWORD (ex. ADMIN_PASSWORD=monmotdepasse ./deploy.sh)" >&2
  exit 1
fi
# Seules les valeurs fournies sont envoyées : les autres gardent leur valeur actuelle.
params=()
[[ -n "${ADMIN_PASSWORD:-}" ]] && params+=("AdminPassword=$ADMIN_PASSWORD")
[[ -n "${DOMAIN_NAME:-}" ]] && params+=("DomainName=$DOMAIN_NAME")
[[ -n "${CERTIFICATE_ARN:-}" ]] && params+=("CertificateArn=$CERTIFICATE_ARN")
[[ -n "${HOSTED_ZONE_ID:-}" ]] && params+=("HostedZoneId=$HOSTED_ZONE_ID")

# Sans aucune de ces variables, l'infrastructure existe déjà : on publie seulement le contenu.
if [[ ${#params[@]} -eq 0 ]]; then
  echo "==> Infrastructure inchangée, publication du contenu"
else
  echo "==> Déploiement de l'infrastructure"
  aws cloudformation deploy --stack-name "$STACK_NAME" --region "$REGION" \
    --template-file infra/template.yaml --no-fail-on-empty-changeset \
    --parameter-overrides "${params[@]}"
fi

out() {
  aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" \
    --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue" --output text
}
BUCKET="$(out BucketName)"
DIST="$(out DistributionId)"

echo "==> Envoi des fichiers vers s3://$BUCKET"
# Pages, styles et scripts : le navigateur revérifie à chaque visite (pas de vieille version
# gardée en mémoire par Safari). Photos et police : gardées une semaine.
FRAIS="public, max-age=0, s-maxage=86400, must-revalidate"
aws s3 sync site/ "s3://$BUCKET/" --delete --region "$REGION" --exclude "photos/LISEZMOI.txt" \
  --exclude "*.html" --exclude "*.css" --exclude "*.js" --exclude "*.txt" \
  --cache-control "public, max-age=604800"
aws s3 sync site/ "s3://$BUCKET/" --delete --region "$REGION" --exclude "*" \
  --include "*.html" --include "*.css" --include "*.js" --include "robots.txt" \
  --cache-control "$FRAIS"

echo "==> Vidage du cache CloudFront"
aws cloudfront create-invalidation --distribution-id "$DIST" --paths "/*" --query "Invalidation.Id" --output text

echo
echo "Site public : $(out SiteUrl)"
echo "Page admin  : $(out AdminUrl)"
