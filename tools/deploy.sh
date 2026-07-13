#!/bin/bash
# Pushes local commits to GitHub, then updates the server: git pull (tracked files),
# git submodule update (feed / seo / git-content plugins), composer install (Kirby —
# kirby/ is composer-managed, not tracked in git, so a plain pull never updates it).
# Requires .deploy.config at project root — see README for setup.
DIR="$(dirname "$(readlink -f "$0")")"
CONFIG="$DIR/../.deploy.config"

if [ ! -f "$CONFIG" ]; then
  echo "Missing .deploy.config — see README for setup"
  exit 1
fi

source "$CONFIG"

echo "→ Pushing to GitHub..."
git push || exit 1

echo "→ Deploying to $_host..."
# Submodule update is scoped to the plugin dirs — kirby/ is composer-managed, not a
# real submodule. composer install runs regardless (`;`) so the Kirby patch always lands.
ssh -i "$_key" "$_host" "cd $_path && \
  git pull && \
  git submodule update --init --recursive \
    site/plugins/kirby3-feed site/plugins/seo site/plugins/kirby-git-content; \
  composer install --no-dev --optimize-autoloader"
