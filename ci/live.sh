#!/usr/bin/env bash
# After a push to the watched branch, wait until Connect serves this commit.
# The app writes the md5 of its manifest.json into <meta name="neon-app-revision">;
# scripts/post_deploy_smoke.sh computes the same md5 from this checkout and polls
# Connect and the Pages cover until both answer, so a pass means this commit is
# what is live.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
bash scripts/post_deploy_smoke.sh
