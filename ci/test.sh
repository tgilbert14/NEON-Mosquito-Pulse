#!/usr/bin/env bash
# This app's own tests. check.yml runs this after the packages are installed;
# run it yourself with `bash ci/test.sh` before you push.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# The browser and the server must agree on message names, and the cover page
# must keep its agreed content.
node scripts/check_custom_message_handlers.mjs
node scripts/check_cover.mjs
# A tab chosen when a site says ready stays chosen: the ready messages go out
# after the flush that switches to Overview and only the loadDone handler says
# ready; the picker map redraws after a ?site= load; Explore closes its popup; a
# dialog opened from a dialog leaves the page scrolling.
# The browser check is scripts/check_tab_after_load.mjs (needs a running app).
Rscript --vanilla scripts/test_ui_contracts.R

# The numbers: sampling opportunities, zeros, indexes and the other helpers.
Rscript --vanilla scripts/test_helpers.R
# The shared climate method: settings, seasons, the stated driver table.
Rscript --vanilla scripts/test_climate.R
# The climate files are this release's, and manifest.json publishes them.
Rscript --vanilla -e 'source("R/climate.R"); climate_ci_check("data", "terrestrial", "mosq_activity")'

# Every bundle has the release, schema and provenance the app expects, and
# manifest.json lists the published files with their checksums and pinned
# package sources.
Rscript --vanilla scripts/verify_bundle.R

# The Atlas feed: rebuild data/annual_signals.rds from the committed bundles
# into a temporary file; the committed file must be identical to it and meet
# the feed contract neon-annual-signals-v1. The fix for a mismatch is to run
# scripts/build_annual_signals.R and commit its output.
feed_dir="$(mktemp -d)"
trap 'rm -rf "$feed_dir"' EXIT
Rscript --vanilla scripts/build_annual_signals.R "$feed_dir/annual_signals.rds" >/dev/null
Rscript --vanilla scripts/test_annual_signals.R "$feed_dir/annual_signals.rds"

# Load a real bundled site (SRER) through the Shiny server and render it.
Rscript --vanilla scripts/test_server_runtime.R
