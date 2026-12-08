#!/bin/bash
# Script deploy dÃ¹ng chung cho má»i mÃ´i trÆ°á»ng (stg | prod) â€” theo mÃ´ hÃ¬nh f2c:
#   $SERVICE          â€” tÃªn service, vd: dhhshop
#   $ENV              â€” stg | prod
#   $IMAGE_TAG        â€” Git tag Ä‘ang phÃ¡t hÃ nh, vd: stag_19.11.2026_v1
#   $FIREBASE_PROJECT â€” Firebase project ID, vd: hddshop-bea07

set -euo pipefail

# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
# 1. Validate cÃ¡c biáº¿n báº¯t buá»™c
# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
REQUIRED_VARS="SERVICE ENV IMAGE_TAG FIREBASE_PROJECT"
MISSING=""
for VAR in ${REQUIRED_VARS}; do
  if [ -z "${!VAR:-}" ]; then
    MISSING="${MISSING} ${VAR}"
  fi
done
if [ -n "${MISSING}" ]; then
  echo "ERROR: Thiáº¿u biáº¿n báº¯t buá»™c:${MISSING}"
  exit 1
fi

if [ "${ENV}" != "stg" ] && [ "${ENV}" != "prod" ]; then
  echo "ERROR: ENV khÃ´ng há»£p lá»‡ '${ENV}' (chá»‰ cháº¥p nháº­n 'stg' hoáº·c 'prod')."
  exit 1
fi

if [ -z "${FIREBASE_SERVICE_ACCOUNT:-}" ]; then
  echo "ERROR: Thiáº¿u FIREBASE_SERVICE_ACCOUNT Ä‘á»ƒ xÃ¡c thá»±c Firebase."
  exit 1
fi

if [ ! -d "build/web" ]; then
  echo "ERROR: KhÃ´ng tÃ¬m tháº¥y thÆ° má»¥c build/web. HÃ£y cháº¡y 'flutter build web' trÆ°á»›c."
  exit 1
fi

echo "==> Service:          ${SERVICE}"
echo "==> Environment:      ${ENV}"
echo "==> Release Tag:      ${IMAGE_TAG}"
echo "==> Firebase Project: ${FIREBASE_PROJECT}"

# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
# 2. Náº¡p Service Account táº¡m thá»i (khÃ´ng ghi vÃ o repo)
# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
SA_FILE="$(mktemp)"
trap 'rm -f "${SA_FILE}"' EXIT
printf '%s' "${FIREBASE_SERVICE_ACCOUNT}" > "${SA_FILE}"
export GOOGLE_APPLICATION_CREDENTIALS="${SA_FILE}"

# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
# 3. Deploy theo mÃ´i trÆ°á»ng (stg = Preview Channel, prod = Live)
# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
echo "==> Deploying Firestore Security Rules -> ${FIREBASE_PROJECT}..."
if ! firebase deploy \
  --only firestore:rules \
  --project "${FIREBASE_PROJECT}" \
  --non-interactive; then
  echo "::warning::Không thể deploy firestore:rules tự động (Service Account thiếu quyền Service Usage / Rules Admin). Tiếp tục deploy Hosting..."
fi

if [ "${ENV}" = "stg" ]; then
  echo "==> Deploying ${SERVICE} @ ${IMAGE_TAG} -> STAGING (Preview Channel: staging)..."
  firebase hosting:channel:deploy staging \
    --expires 7d \
    --project "${FIREBASE_PROJECT}"
else
  echo "==> Deploying ${SERVICE} @ ${IMAGE_TAG} -> PRODUCTION (Live Hosting)..."
  firebase deploy \
    --only hosting \
    --project "${FIREBASE_PROJECT}" \
    --message "Release ${SERVICE} @ ${IMAGE_TAG}"
fi

echo "==> Deployed ${SERVICE} (${ENV}) @ ${IMAGE_TAG} successfully!"
