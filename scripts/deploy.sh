#!/usr/bin/env bash
# Usage: ./scripts/deploy.sh <staging|production>
set -euo pipefail

cd "$(dirname "$0")/.."

TARGET="${1:?Usage: deploy.sh <staging|production>}"

case "$TARGET" in
  staging|production) ;;
  *) echo "Unknown target: $TARGET (expected staging or production)" >&2; exit 1 ;;
esac

echo "==> Gates: lint + test"
make lint
make test

echo "==> Building container image"
GIT_SHA="$(git rev-parse --short HEAD)"
IMAGE="my-project:${GIT_SHA}"
docker build -t "$IMAGE" .

echo "==> Deploying $IMAGE to $TARGET"
# Replace with your real deploy command, e.g.:
#   flyctl deploy --app "myapp-$TARGET" --image "$IMAGE"
#   aws ecs update-service --cluster "$TARGET" --service my-project --force-new-deployment
echo "(placeholder — wire up your actual deploy command here)"
