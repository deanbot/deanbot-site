#!/bin/bash
# Deploy from this machine. Two channels:
#   1. git — push to GitHub, pull on the server (tracked files: templates, css,
#      deanbot-* plugins, content merges).
#   2. rsync — ship the locally-built code the server can't build itself:
#      kirby/ + vendor/ (composer-managed, no composer on the server) and the
#      three submodule plugins (feed / seo / git-content, bundled vendor included).
# Build locally first: `composer install` (+ `git submodule update --init`).
# Requires .deploy.config at project root — see README for setup.
DIR="$(dirname "$(readlink -f "$0")")"
ROOT="$(cd "$DIR/.." && pwd)"
CONFIG="$ROOT/.deploy.config"

if [ ! -f "$CONFIG" ]; then
  echo "Missing .deploy.config — see README for setup"
  exit 1
fi

source "$CONFIG"

if [ ! -f "$ROOT/kirby/bootstrap.php" ] || [ ! -f "$ROOT/vendor/autoload.php" ]; then
  echo "kirby/ or vendor/ missing — run composer install first"
  exit 1
fi

if [ ! -f "$ROOT/site/plugins/seo/index.php" ]; then
  echo "Submodule plugins not checked out — run git submodule update --init"
  exit 1
fi

echo "→ Pushing to GitHub..."
git push || exit 1

echo "→ Pulling tracked files on $_host..."
ssh -i "$_key" "$_host" "git -C $_path pull" || exit 1

echo "→ Syncing built code (kirby, vendor, submodule plugins)..."
rsync -az --delete --exclude='.git' -e "ssh -i $_key" \
  "$ROOT/kirby" "$ROOT/vendor" "$_host:$_path/" || exit 1
rsync -az --delete --exclude='.git' -e "ssh -i $_key" \
  "$ROOT/site/plugins/kirby3-feed" "$ROOT/site/plugins/seo" "$ROOT/site/plugins/kirby-git-content" \
  "$_host:$_path/site/plugins/" || exit 1

echo "✓ Deployed"
