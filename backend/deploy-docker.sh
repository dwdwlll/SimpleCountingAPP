#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE_NAME="${IMAGE_NAME:-simplecounting-backend}"
CONTAINER_NAME="${CONTAINER_NAME:-simplecounting-backend}"
HOST_PORT="${HOST_PORT:-5678}"
CONTAINER_PORT="${CONTAINER_PORT:-5678}"
ENV_FILE="${ENV_FILE:-${ROOT_DIR}/.env}"

if ! command -v docker >/dev/null 2>&1; then
    echo "Error: docker command not found." >&2
    exit 1
fi

if [[ ! -f "${ENV_FILE}" ]]; then
    echo "Error: env file not found: ${ENV_FILE}" >&2
    echo "Create .env first, or set ENV_FILE=/path/to/your.env" >&2
    exit 1
fi

cd "${ROOT_DIR}"

echo "Building image: ${IMAGE_NAME}"
docker build -t "${IMAGE_NAME}" .

if docker ps -a --format '{{.Names}}' | grep -qx "${CONTAINER_NAME}"; then
    echo "Removing existing container: ${CONTAINER_NAME}"
    docker rm -f "${CONTAINER_NAME}"
fi

echo "Starting container: ${CONTAINER_NAME}"
docker run -d \
    --name "${CONTAINER_NAME}" \
    --restart unless-stopped \
    --env-file "${ENV_FILE}" \
    -p "${HOST_PORT}:${CONTAINER_PORT}" \
    "${IMAGE_NAME}"

echo "Container is running on port ${HOST_PORT}"
