#!/usr/bin/env bash
# This app's own tests. check.yml runs this after the packages are installed;
# run it yourself with `bash ci/test.sh` before you push.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# The browser and the server must agree on message names, and the cover page
# must keep its agreed content.
node scripts/check_custom_message_handlers.mjs
node scripts/check_cover.mjs

# The numbers: sampling opportunities, zeros, indexes and the other helpers.
Rscript --vanilla scripts/test_helpers.R

# Every bundle has the release, schema and provenance the app expects, and
# manifest.json lists the published files with their checksums and pinned
# package sources.
Rscript --vanilla scripts/verify_bundle.R

# Load a real bundled site (SRER) through the Shiny server and render it.
Rscript --vanilla scripts/test_server_runtime.R
