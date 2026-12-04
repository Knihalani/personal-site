#!/usr/bin/env sh
# Build the static site and deploy it to Cloudflare Pages (project "kaiav", served at kaiav.dev and kaiav.pages.dev).
# Needs an API token with Account > Cloudflare Pages > Edit, in CLOUDFLARE_API_TOKEN (or CLOUDFLARE_API_KEY).
# The account id is set so wrangler skips its /memberships lookup, which a Pages-only token is not allowed to make.
set -e
export CLOUDFLARE_API_TOKEN="${CLOUDFLARE_API_TOKEN:-$CLOUDFLARE_API_KEY}"
export CLOUDFLARE_ACCOUNT_ID="${CLOUDFLARE_ACCOUNT_ID:-058417b93cd57e6fe0f688aae83ebe17}"
# dist ships index.html (minified), 404.html (the 404 keeps unknown paths, /favicon.ico included, from getting the whole
# site) and _headers (caching and security headers, CSP included: Cloudflare Pages reads it from the deploy root)
rm -rf dist
python3 build.py --out dist >/dev/null && rm -f dist/site.html
test -s dist/_headers || { echo 'build did not write dist/_headers' >&2; exit 1; }
npx --yes wrangler@3 pages project create kaiav --production-branch main 2>/dev/null || true
# a deploy goes live (kaiav.dev) only when its branch is the project's production branch, so ask the project which it is
BRANCH=$(curl -s -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
  "https://api.cloudflare.com/client/v4/accounts/$CLOUDFLARE_ACCOUNT_ID/pages/projects/kaiav" |
  python3 -c "import sys,json; print(json.load(sys.stdin)['result']['production_branch'])" 2>/dev/null || true)
BRANCH="${BRANCH:-main}"
echo "deploying to branch: $BRANCH"
npx --yes wrangler@3 pages deploy dist --project-name kaiav --branch "$BRANCH" --commit-dirty=true
