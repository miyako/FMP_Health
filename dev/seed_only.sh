#!/bin/bash
# Recreate the data file and seed it, then quit cleanly. Used before taking the
# README screenshots so they show pristine sample data (test_all leaves a
# 更新ログ entry behind).
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf Project/Data
docker_guard() { :; }
cat > Project/Sources/Methods/_Seed_only.4dm <<'4DM'
//%attributes = {"invisible":true}
SeedData
QUIT 4D
4DM
./dev/run4d.sh _Seed_only "$@"
