#!/usr/bin/env bash
# Publish the playdoink.com home page (hub/) to the box.
#
#   scripts/deploy-hub.sh             # back up the live hub, then upload hub/
#   scripts/deploy-hub.sh --dry-run   # show what would change, upload nothing
#
# Run from your own machine (needs rsync and ssh access as sysop). On the box:
#   /var/www/playdoink.com/hub   the home page folder nginx serves for playdoink.com
#
# Each run first copies the live folder to ~/hub-backups/<timestamp> on the box.
# Rollback: rsync -a ~/hub-backups/<timestamp>/ /var/www/playdoink.com/hub/ (on the box).
# Files that exist only on the box are left alone (no --delete).

set -euo pipefail

HOST="${PLAYDOINK_HOST:-sysop@playdoink.com}"
SITE_URL="${PLAYDOINK_URL:-https://playdoink.com}"
WEB_DIR=/var/www/playdoink.com/hub

DRY_RUN=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

cd "$(dirname "$0")/.."

# Symbolic modes so this also works with macOS's old rsync 2.6.9.
# Files 644 and folders 755, or nginx answers 403.
RSYNC_OPTS=(-rltvz --exclude .well-known --exclude .DS_Store --chmod=Du=rwx,Dgo=rx,Fu=rw,Fgo=r)

if [[ "$DRY_RUN" == 1 ]]; then
  echo "==> Dry run: what would change in $WEB_DIR"
  rsync "${RSYNC_OPTS[@]}" --dry-run hub/ "$HOST:$WEB_DIR/"
  exit 0
fi

STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="hub-backups/$STAMP"

echo "==> Backing up the live hub to ~/$BACKUP on $HOST"
ssh "$HOST" "mkdir -p ~/$BACKUP && cp -a $WEB_DIR/. ~/$BACKUP/"

echo "==> Uploading hub/"
rsync "${RSYNC_OPTS[@]}" hub/ "$HOST:$WEB_DIR/"

echo "==> Checking the live site"
curl -fsS -o /dev/null -w "home page: HTTP %{http_code}\n" "$SITE_URL/"

echo "==> Published. Backup of the previous version: ~/$BACKUP on $HOST"
