#!/usr/bin/env bash

install -d -m 0700 "$(dirname "$SECRET_FILE")"
umask 077
key=$(head -c 32 /dev/urandom | sha256sum | cut -d' ' -f1)
printf 'SEARX_SECRET_KEY=sx%s\n' "$key" >"$SECRET_FILE"
