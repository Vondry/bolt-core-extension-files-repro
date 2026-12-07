#!/usr/bin/env bash
# Reproduces: removing ANY Composer package from a Bolt 6 project deletes the services and routes
# files of ALL installed extensions, after which Bolt can no longer boot.
#
# Requirements: PHP >= 8.2 with the extensions bolt/project needs, Composer 2.
# Usage:        ./reproduce.sh [directory]   (default: ./bolt-project)
set -euo pipefail

DIR="${1:-bolt-project}"
rm -rf "$DIR"

echo "== 1. A stock bolt/project"
composer create-project bolt/project "$DIR" --no-interaction --no-progress --quiet
cd "$DIR"
echo "bolt/core $(composer show bolt/core | sed -n 's/^versions : \* //p')"

files() { ls config/packages/extension_*.yaml config/routes/extension_*.yaml 2>/dev/null || true; }
echo "Extension services and routes files:"; files
php bin/console about > /dev/null && echo "Bolt boots."

echo
echo "== 2. Install and remove a package that has nothing to do with Bolt (brick/math)"
composer require brick/math --no-interaction --no-progress --quiet
composer remove brick/math --no-interaction --no-progress

echo
echo "== 3. Result"
echo "Extension services and routes files:"; files
if [ -z "$(files)" ]; then
    echo "-> All of them are gone, although no extension was removed."
fi
php bin/console about 2>&1 | grep -m1 -E 'Cannot autowire|Environment' || true
