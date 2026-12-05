#!/usr/bin/env bash
set -euo pipefail

# mesma branch que os pipelines usam em cada ambiente
case "$ENVIRONMENT" in
  dev)  REF=develop ;;
  prod) REF=main ;;
  hom)
    ULTIMA=$(gh api "repos/$REPO/branches?per_page=100" --paginate --jq '.[].name' \
      | sed -n 's|^release/v||p' | sort -V | tail -n 1)
    REF=${ULTIMA:+release/v$ULTIMA}
    ;;
esac

if [ -z "$REF" ]; then
  if [ "$DESTROY" == "true" ]; then
    echo "$REPO não tem release, hom nunca subiu daqui"
    exit 0
  fi
  echo "$REPO não tem release para subir hom" >&2
  exit 1
fi

ID="ks-$GITHUB_RUN_ID-$GITHUB_RUN_ATTEMPT-$ENVIRONMENT"
ACAO=$([ "$DESTROY" == "true" ] && echo destroy || echo deploy)
echo "$ACAO de $ENVIRONMENT em $REPO a partir de $REF"

gh workflow run deploy-manual.yml -R "$REPO" --ref "$REF" \
  -f environment="$ENVIRONMENT" -f destroy="$DESTROY" -f id="$ID"

# o dispatch não devolve o id da execução, então acha pelo nome
RUN=""
for i in $(seq 1 30); do
  RUN=$(gh run list -R "$REPO" --workflow deploy-manual.yml --limit 20 --json databaseId,displayTitle \
    --jq ".[] | select(.displayTitle | endswith(\"$ID\")) | .databaseId" | head -n 1)
  [ -n "$RUN" ] && break
  sleep 5
done
[ -n "$RUN" ] || { echo "a execução não apareceu em $REPO" >&2; exit 1; }

URL="https://github.com/$REPO/actions/runs/$RUN"
echo "$URL"
echo "- $ACAO $ENVIRONMENT: [${REPO#Teplotax/}]($URL)" >> "$GITHUB_STEP_SUMMARY"

gh run watch "$RUN" -R "$REPO" --exit-status --interval 30 > /dev/null
