#!/usr/bin/env bash
source "$(dirname "$0")/local.sh"
importer
tail -4 "$S/import.log"
