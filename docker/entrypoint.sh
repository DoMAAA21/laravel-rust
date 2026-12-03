#!/bin/sh
set -eu

if [ "${RUN_MIGRATIONS:-true}" = "true" ]; then
    ./laravel-rust migrate --force
fi

exec "$@"
