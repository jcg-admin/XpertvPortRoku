#!/usr/bin/env bash
set -eu
exec bash "$(dirname "$0")/../../build/provision.sh" "$@"
