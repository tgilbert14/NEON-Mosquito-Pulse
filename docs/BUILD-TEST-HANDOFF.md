# Mosquito Pulse build and test handoff

## 2026-07-26 · Pass 6 foundation (America/Phoenix)

### Scope

Release/manifest and scientific-contract audit; opportunity-complete effort and zero-catch rebuild; static Living Poster on Pages and in the app; responsive/accessibility QA; safe refresh and production gates.

### Baseline

- Repository default branch: `master`.
- Baseline revision: `f640a35b11fb52afe6f4c04853a6a15f245a3fc4`.
- Existing committed roster: 46 sites; RELEASE-2026 canonical roster: 47 (PUUM missing).
- Existing manifest: 91 packages, 107 files, seven tracked checksum mismatches, moving package sources.
- Only workflow wrote refreshed bytes directly to `master`, could succeed without rebuilding, and accepted a partial ≥30-site pull.
- Existing effort key was `plotID × collectDate`; this could collapse day and night intervals.
- Invalid/missing `proportionIdentified` silently became 1×.
- Site activity was derived from species-level rows despite documentation promising coarser target catch in the total.
- Pages and app first screen used animated/remote-dependent presentation rather than the suite's final static Living Poster.

### Implemented on review branch

- Branch: `agent/mosquito-pass6-foundation`.
- Foundation commit: `56eae0d`.
- RELEASE-2026 producer/validator run: `30206874424` (in progress at this entry).
- Added exact opportunity/outcome contract in `R/mos_bundle_contract.R` and executable fixtures in `scripts/test_helpers.R`.
- Added 47-site staging, source receipts, strict bundle/manifest verification, pinned CI, review-only refresh publication, and semantic production smoke tests.
- Added static local Living Poster art to Pages and the Shiny landing, with provenance and fixed SHA-256 checks.
- Removed remote fonts/CDNs from app startup and removed the tracked scratch artifact `50`.

### Local checks completed

- `node --check www/app.js`
- `node --check www/pincards.js`
- `node scripts/check_custom_message_handlers.mjs`
- `node scripts/check_cover.mjs`
- `bash -n scripts/post_deploy_smoke.sh`
- `ruby` YAML parse for all workflow files
- `git diff --check`

All completed successfully. R 4.5.2 is not installed locally; GitHub's pinned Jammy validator is authoritative.

### Required closeout

1. Wait for run `30206874424`; fix source/schema failures without weakening gates.
2. Bring the exact validated 47-site artifact onto the final review branch.
3. Generate and commit the exact validated manifest.
4. Run desktop/mobile Pages and app QA, keyboard/focus checks, and semantic production checks.
5. Open a ready PR, require green exact-head CI, merge, verify exact merge CI/Pages/Connect, and record hashes/counts here.
6. Update the Driver register and implication backlog without rebuilding Driver artifacts.

### Residual boundaries

- Climate overlays remain available for the prior 46-site environmental set; PUUM is held from climate-gradient placement until an equivalent pinned overlay is available.
- `DP1.10043.001` contains mosquito catches, not pathogen test results. No infection or risk inference is supported.

## 2026-07-26 · Passes 6–8 production closeout (America/Phoenix)

### Release result

- Production revision: `935420e1e1aa79dcc3cf54d03ef150f6f0332b8d` on `master`.
- Foundation PR: [#3](https://github.com/tgilbert14/NEON-Mosquito-Pulse/pull/3), exact head `c1c0783eb762b3c97361f3e1b476caf06c9d34a4`, merge `1522048ed76d16f4d34ece6b2c2c946153bc48b0`.
- Runtime lifecycle hotfix PR: [#4](https://github.com/tgilbert14/NEON-Mosquito-Pulse/pull/4), exact head `c909ef2fe3de32af631bd70bf71bfa278448fe05`, merge `68aef412015c6ffb4856cb64e2b132a59a762e7b`.
- Interaction-target polish PR: [#5](https://github.com/tgilbert14/NEON-Mosquito-Pulse/pull/5), exact head `24e0eb745691c68707951a2d32706e2a505de197`, merge `935420e1e1aa79dcc3cf54d03ef150f6f0332b8d`.
- Live Pages: <https://tgilbert14.github.io/NEON-Mosquito-Pulse/>.
- Live Connect app: <https://019ef0b1-0099-c999-1edc-4d47826044cc.share.connect.posit.cloud/>.

### Immutable release and manifest evidence

- Exact empty-staging RELEASE-2026 producer/validator run: `30207972162`.
- Validator artifact: 47 site bundles; 223,048 combined effort/catch rows; 55,114 valid opportunities; 25,076 supported zero catches; 103,887 catch rows; 82,875 held rows.
- Validated data artifact SHA-256: `2679408c4af5387811f2b3ac12642ea22b962fd996c855eb9216e0545838f3ed` (artifact `8634540770`).
- Source receipt: 47 site rows plus header; SHA-256 `00bba55dcfa4fdba2f9f9400e53cbff319d3a9281eacd6fb32e7b533aaa4f826`.
- Final Connect manifest: R 4.5.2, 91 pinned packages, 112 runtime files; SHA-256 `acef14509ce44347d53a99b252cd92814797df1698b5a4365c9e0ac0724cc4ce`.
- Integrated-head no-download refresh reproduction: run `30211449455`, all producer/validator/publisher jobs passed with no release-byte diff.
- The exact producer and validator succeeded in run `30207972162`; its overall run was red only because the default Actions token could not open the review PR after safely publishing `automation/mosquito-release-2026`. The publisher now treats that permission boundary as a successful safe branch publication and emits a notice.

### Exact CI and deployment evidence

- Foundation PR CI `30211462476`; merge CI `30212048494`; Pages `30212048059`; production smoke `30212048468`: passed.
- Runtime hotfix PR CI `30212805885`; merge CI `30212882395`; Pages `30212882153`; production smoke `30212882466`: passed.
- Final accessibility PR CI `30213142660`; merge CI `30213225754`; Pages `30213225369`; production smoke `30213225753`: passed on exact `935420e`.
- CI parses all R/JS, runs opportunity/zero/expansion contracts, regenerates and compares the exact manifest, verifies all bundles/indexes/receipts, sources the app offline, and renders SRER through `shiny::testServer()`.

### Browser and accessibility evidence

- Pages passed 1440, 768, 390, and 320 px checks with no horizontal overflow, no cover animation, one Driver route, one primary CTA, local art, and descriptive figure text.
- Pages markers and app markers are `mosquito-pulse-poster-v1` and `mosquito-pulse-v1`.
- At 390 px, a fresh production Connect session had zero `.shiny-output-error` nodes before selection and after opening SRER; the page remained 375 CSS px wide with no overflow.
- SRER rendered 18 species, 1,075 rounded 24-hour effort units, activity-index boundaries, and the explicit no-pathogen/no-health-risk statement.
- The 19 audited loaded-view controls (change/report, info popovers, tabs, and expand controls) all measured at least 44 × 44 CSS px in final production.
- Skip link, landmark/heading structure, descriptive image alternative, reduced-motion rules, visible high-contrast focus outlines, and 44 px cover controls were checked. No remote font or CDN is required to boot.

### Failure found and corrected during acceptance

The first production browser pass found `heroStats` and `siteInsights` in generic Shiny error states even though the shell and semantic marker loaded. Both outputs ran before a site bundle existed. PR #4 added explicit pre-load reactive guards and a permanent regression that requires quiet pre-load suspension plus successful real-bundle output rendering. Acceptance resumed only after a fresh production session passed both states.

### Art provenance

- Source PNG SHA-256: `120e4397b5ab74c3b9c2d1636568e5904fe0268b1f4cad9a77f86941ecf14581`.
- Pages/app WebP SHA-256: `aa6098780e1029cf4beb1d3afe967ac42a102e05df1c1f0afbf752520138e110`.
- Social image SHA-256: `3ac459d280f2703ba80ed92ed31a102781601ab15e85437476f4d2239598fd11`.
- The complete generation prompt, selection rationale, derivation chain, and file hashes are locked in `docs/ART-PROVENANCE.md`.

### Residual boundary and next action

- **HOLD:** PUUM remains eligible throughout the mosquito app but is excluded from climate-gradient placement until an equivalent pinned climate overlay exists.
- Next action: update the Driver Cascade register and implication backlog with this exact evidence without changing Driver release artifacts.

## 2026-07-26 13:18 MST · Living Poster flow correction (America/Phoenix)

### Scope and decision

- User review correctly found that the Pages cover did not match the finalized
  Small Mammal/Vegetation flow. It placed a second headline, methods lead, three
  numbered science cards, and a two-card CAN/CANNOT block between the poster and
  footer.
- Decision: **NONE / NO DRIVER BYTE CHANGE**. This is a Pages presentation and
  suite-frame correction only. No app runtime, source, bundle, opportunity state,
  estimator, manifest, or ecological disposition changed.
- Branch: `agent/mosquito-cover-trim`, based on clean synchronized receipt master
  `91b4c713ebbdc717128de584273b995ec49dd622`.

### Implemented

- Removed the complete public methods/card layer. The page now contains one poster
  landmark followed directly by the compact footer used by the approved reference
  covers.
- Aligned the visible frame to Desert Data Labs identity, one Driver route,
  `NEON Mosquito Pulse · unofficial`, the existing hook/promise/CTA, explicit art
  boundary, one collapsed `What am I looking at?` disclosure, Source, and Feedback.
- Kept the load-bearing science boundary in the collapsed disclosure: supported
  zero catches remain distinct from missed/unusable intervals, the metric remains
  a 24-trap-hour activity index, and population/pathogen/risk/causal claims remain
  forbidden.
- Added a stable H1 accessible name, ink-colored footer focus rings, 44 px
  disclosure/source/feedback targets, WebP-with-PNG-fallback picture markup,
  high-priority asynchronous image decoding, and the approved artwork-first mobile
  order. The `mosquito-pulse-poster-v1` production marker remains unchanged.
- Strengthened `scripts/check_cover.mjs` so the poster must be the main landmark,
  retain exactly one CTA and Driver route, include one compact honesty disclosure,
  and reject reintroduced methods/truth/boundary blocks.

### Validation before publication

- `node --check scripts/check_cover.mjs`: PASS.
- `node scripts/check_cover.mjs`: PASS; Pages/app assets remain local,
  accessible, and provenance-locked.
- `git diff --check`: PASS; stale method/card copy scan returned zero matches.
- Fresh local browser DOM and visual QA passed at 1440×900, 390×844, and 320×800.
  Every width had `scrollWidth == clientWidth`, one H1, one CTA, one Driver route,
  zero H2/method/card blocks, a 52 px CTA, and a 44 px honesty control. At 390 and
  320 the artwork leads, the CTA remains within the first viewport, and the footer
  begins exactly at 844 and 800 CSS px respectively.
- Desktop and 390 screenshots visually confirmed the complete artwork, readable
  hook/promise/CTA, and compact footer rhythm. The first port of the reference
  mobile gradient obscured this darker artwork; acceptance failed, the overlay was
  removed at ≤700 px, and the repeated screenshot showed the full wetland/trap art.
- `xmllint --html` was not treated as an HTML5 gate because the installed legacy
  parser rejects standard `main`, `header`, `nav`, `figure`, `footer`, `details`,
  and SVG elements. The live browser DOM, semantic snapshot, and executable cover
  contract are the applicable gates.

### Release/non-impact state

- `docs/index.html` and the documentation/test files are outside the Connect app
  manifest allowlist; `manifest.json` therefore remains the exact released
  91-package/112-file family with SHA-256
  `acef14509ce44347d53a99b252cd92814797df1698b5a4365c9e0ac0724cc4ce`.
- Poster PNG/WebP/social-card hashes remain
  `120e4397b5ab74c3b9c2d1636568e5904fe0268b1f4cad9a77f86941ecf14581`,
  `aa6098780e1029cf4beb1d3afe967ac42a102e05df1c1f0afbf752520138e110`,
  and `3ac459d280f2703ba80ed92ed31a102781601ab15e85437476f4d2239598fd11`.
- Exact PR-head CI, merge identity, merge CI, Pages deployment, and live production
  recheck are pending publication and must be appended in the closeout receipt.

### Residual risk and next action

- Browser coverage is finite; the in-app first-run poster is already concise and
  remains deliberately unchanged to avoid a presentation-only runtime/manifest
  churn. Its full site picker and methods belong inside the product flow.
- Publish this candidate through a ready PR, require exact-head CI, merge, verify
  exact master CI and Pages, append the publication receipt, then reconcile the
  Driver suite register without changing Driver release artifacts.

## 2026-07-26 13:31 MST · Living Poster flow correction publication receipt (America/Phoenix)

### Exact GitHub authority

- Ready PR [#7](https://github.com/tgilbert14/NEON-Mosquito-Pulse/pull/7)
  published exact candidate `db732ebaa1173f92e5a36511401060b4224cdde7`.
- Exact PR-head validation run `30218822559`: PASS, including pinned R/package
  contracts, scientific helpers, exact manifest regeneration, bundle/receipt
  validation, offline app sourcing, cover contract, and real SRER server render.
- PR #7 merged to `master` as
  `ec0f2ba4df71040d1760c23338da39233b92db96`.
- Exact merged-master validation run `30218905672`: PASS.
- Exact Pages build/deploy run `30218905198`: PASS on `ec0f2ba`.
- Exact production semantic smoke run `30218905626`: PASS on `ec0f2ba`.

### Fresh production acceptance

- Cache-busted Pages authority:
  <https://tgilbert14.github.io/NEON-Mosquito-Pulse/?trim=ec0f2ba>.
- Fresh live browser QA passed at 1440×900, 390×844, and 320×800 with no
  horizontal overflow, one H1, one CTA, one Driver route, zero H2/method/card
  blocks, a 52 px CTA, and a 44 px collapsed honesty control.
- At 390 and 320 px the full artwork loads first, the CTA remains in the first
  viewport, and the compact footer starts exactly at 844 and 800 CSS px. At
  desktop width the poster occupies the full first viewport and the footer begins
  at 900 CSS px.
- The production WebP completed at its intrinsic 1200×800 dimensions, with the
  local PNG fallback retained. Browser warning/error logs were empty.
- Visual inspection confirmed the complete wetland/trap artwork, readable
  hook/promise/CTA, explicit illustration label, and direct transition from the
  poster to the compact footer/disclosure.

### Closed decision

- **NONE / NO DRIVER BYTE CHANGE** remains final. This publication changes only
  the Pages presentation and cover regression contract. The Connect runtime,
  RELEASE-2026 source and bundles, opportunity/zero states, estimators, and exact
  manifest remain unchanged.
- The next suite action is Driver register reconciliation, followed by the Birds
  product pass.

## 2026-08-03 EDT - restricted publisher repair candidate / Codex

- Audited scheduled refresh run `30736660919`. Its producer and validator stages
  passed and published exact candidate `ef43cc445d9f3e9b2b4e3fc49968b18255e0e9e6`
  to `automation/mosquito-release-2026`; only workflow-authored PR creation failed
  because the repository correctly forbids Actions from creating or approving
  pull requests.
- Replaced that prohibited final action with a reviewer-authenticated handoff.
  The publisher retains its stale-`master` guard, now requires the promotion
  commit to be a direct child of the validated producer revision, publishes only
  with a lease, polls the remote branch to its exact SHA, and refuses ambiguous or
  mismatched PR identity.
- When no PR exists, the successful run summary exposes the exact branch, head,
  validator run, and GitHub compare link for a repository write user. When one
  exact PR exists, the workflow comments the exact-head approval requirement; it
  never creates or merges a PR and never writes `master`.
- Local evidence: the workflow parses as YAML, all 12 embedded shell blocks pass
  `bash -n`, and `git diff --check` passes. This is a workflow-only repair; no
  scientific helper, bundle, data, manifest, app, or Pages byte changed.
- Next concrete action: publish this repair through exact-head review CI, merge it,
  then open and validate the already-produced refresh candidate with a
  reviewer-authenticated PR before any production promotion.

## 2026-08-04 EDT · [Codex] suite-synthesis governance clarification

### Scope and decision

- Documentation-only clarification on branch
  `agent/suite-synthesis-mosquito-governance`, based on clean current default head
  `c86d775b8870995018818a48199899ca5670fc53`.
- The Driver knowledge package now records two independent axes. **ADOPT** applies
  to the opportunity/outcome-state reconciliation and restricted,
  reviewer-authenticated publisher contracts. The ecological signal remains
  **CONTEXT / HOLD DRIVER INGESTION / NO DRIVER BYTE CHANGE**.
- No runtime, source, data, bundle, estimator, manifest, Pages asset, or workflow
  file changed in this clarification.

### Exact authority and synthesis evidence

- Science/data/runtime authority remains `935420e1e1aa79dcc3cf54d03ef150f6f0332b8d`;
  documentation/receipt authority remains
  `91b4c713ebbdc717128de584273b995ec49dd622`.
- Compact Pages authority remains
  `ec0f2ba4df71040d1760c23338da39233b92db96`; cover receipt remains
  `6450f0197ac3ee535c0059b80a5e041b5dfe0b9a`.
- Current default/workflow head
  `c86d775b8870995018818a48199899ca5670fc53` is platform-only. Current-head
  validation `30819020636`, Pages `30819018628`, production smoke `30819021005`,
  and full refresh workflow `30863101351` are green.
- Measured Driver synthesis diagnostic: 203 app-supported site-years; 200 direct
  Driver-calendar matches across 46 sites; 7 sites with at least 6 matched
  supported years. PUUM is outside the Driver site roster. This support is a
  compatibility diagnostic, not an eligible adapter, registered model, or vote.

### Commands and outcomes

- `git status --short --branch`; `git branch --show-current`; `git rev-parse HEAD`:
  PASS — clean starting tree on the expected branch and exact default head.
- Complete reads of `AGENTS.md`, `docs/BUILD-TEST-HANDOFF.md`,
  `docs/SCIENCE-CONTRACT.md`, `docs/DRIVER-KNOWLEDGE-PACKAGE.md`, and the Driver's
  `docs/NEON-SUITE-LEARNING-LOOP.md`, `docs/NEON-SUITE-REVAMP-PLAN.md`, and
  `docs/neonize-playbook.md`: PASS — local and central decision vocabulary agree.
- `git log --oneline --decorate -12`; `git show --stat --oneline --summary` for
  `c86d775`, `935420e`, `91b4c71`, `ec0f2ba`, and `6450f01`: PASS — the authority
  domains and platform-only current head are locally present and distinct.
- `git diff --check`; required-decision/revision text scan; changed-path allowlist:
  PASS — documentation is internally explicit and only the knowledge package plus
  this append-only handoff changed.

### Residual risk and next action

- No Driver adapter or registered mosquito mechanism exists. The measured calendar
  overlap cannot be promoted from support to inference without those independent
  gates; PUUM's climate placement also remains held.
- Next action: pin this clarified package in the central Driver synthesis ledger;
  keep mosquito ecological ingestion held until an independent adapter, registered
  model, and old/new parity review clear the Driver gate.

## 2026-08-04 EDT · [Codex] exact-manifest CI dependency repair

- PR #10 validation run `30940598982` passed the scientific helper contracts,
  exact release/bundle checks, offline source check, and real SRER server render.
  Its final byte gate correctly failed because the validation environment resolved
  bare `bslib` to current CRAN `0.12.0`, while the committed exact manifest records
  `bslib` `0.11.0` from the dated release environment.
- Pinned `bslib@0.11.0` in both manifest-producing dependency lists:
  `.github/workflows/ci.yml` and the validator job in
  `.github/workflows/refresh-data.yml`. Rolled only those two dependency-cache keys
  so an older resolved library cannot mask the corrected pin.
- YAML parsing, the two-workflow pin/cache static audit, local parsing of
  `scripts/write_manifest.R`, changed-path review, and `git diff --check`: PASS.
- This is a CI/release-platform repair. No source product, bundle, estimator,
  application, Pages asset, committed manifest, or Driver artifact changed; the
  suite-contract ADOPT versus ecological CONTEXT/HOLD split remains unchanged.
- Residual risk: exact Linux R 4.5.2 installation and byte-identical manifest
  reproduction require the amended GitHub run.
- Next action: push the amended exact PR head, require the contracts check to pass,
  then merge by that reviewed head and record the merged/default-branch receipts.

## 2026-08-05 19:34:41 MST · [Codex] visible art-label removal candidate

### Scope and contract

- Work began from clean exact `origin/master`
  `ff505c9f64dd3b99bc543f4078eb2e4dddb6a0f1` on branch
  `agent/remove-cover-art-disclaimer`. The watched production branch remains
  `master`; Pages remains <https://tgilbert14.github.io/NEON-Mosquito-Pulse/>,
  and the git-backed Connect app remains
  <https://019ef0b1-0099-c999-1edc-4d47826044cc.share.connect.posit.cloud/>.
  Nothing was pushed, merged, dispatched, or deployed in this local pass.
- Removed only the visible Pages label “Editorial illustration—not a field
  photograph or data record.” and in-app label “Illustration · not a
  measurement,” plus their caption-only CSS. Descriptive alt text remains exact
  on both surfaces and still identifies the screenprint, mosquito, moonlit
  wetland, and scientifically accurate unlit CO₂ fan trap with cooler, hose, fan,
  and catch cup. The local art and social bytes are unchanged.
- The current policy now makes the boundary durable without an on-face badge:
  `AGENTS.md`, `docs/SCIENCE-CONTRACT.md`, `docs/ART-PROVENANCE.md`,
  `docs/neonize-playbook.md`, and `docs/DRIVER-KNOWLEDGE-PACKAGE.md` require
  descriptive alt text, recorded provenance, and protocol-accurate unlit-trap
  depiction while prohibiting a visible art badge/caption. Historical entries in
  this handoff were preserved verbatim.
- `scripts/check_cover.mjs` replaces both hard presence requirements with explicit
  absence assertions for both retired labels and for Pages/app `figcaption`
  markup. It retains the existing descriptive-alt, exact asset-hash, local-only,
  hook/promise/CTA, one-Driver-route, and compact scientific-disclosure gates.

### Local verification and generated-byte boundary

- PASS on Node `v24.4.1` and R `4.5.3`: cover-checker syntax and complete cover
  contract; five-handler contract; both app JavaScript parses; all app/helper/
  script R parses; post-deploy shell parse; and final `git diff --check`.
- The package-complete scientific helper, real-server, and bundle-verifier
  commands were attempted but stopped before assertions because the local library
  lacks `dplyr`, `shiny`, and `tibble`. `Rscript --vanilla
  scripts/write_manifest.R` stopped before writing because local `rsconnect` is
  absent. The tracked manifest was not hand-edited; its `ui.R` and
  `www/poster.css` checksums remain a required pinned-validator promotion.
- Exact promotion route after pushing the review commit: dispatch workflow
  `Propose immutable NEON mosquito refresh` on that branch with
  `skip_download=true`. Its pinned R 4.5.2 validator regenerates and verifies the
  release, then uploads `mosquito-release-2026-<reviewed-head>` containing
  `data/`, `data-sample/`, and `manifest.json`. Inspect the artifact, promote only
  its exact `manifest.json` for this unchanged-data scope, and rerun exact-head CI.
  The ordinary CI workflow does not upload a validated manifest candidate.
- Decision: **NONE / NO DRIVER BYTE CHANGE** (`cover-system`, `suite-platform`).
  No release source, opportunity/outcome state, effort, expansion, estimator,
  support, bundle, search index, ecological disposition, or Driver artifact
  changed. No repository temporary artifact required cleanup.

### Next action

Push the local commit for review, use the pinned artifact route above to promote
the exact manifest, and merge only a green exact head. Production is an automatic
git-backed publish from watched `master`; `.github/workflows/post-deploy.yml` does
not deploy. Its `Verify Mosquito production` workflow runs on the merge (and can
be manually dispatched) and must observe Pages marker
`mosquito-pulse-poster-v1` plus Connect marker `mosquito-pulse-v1` with no host
error before responsive/browser acceptance.

## 2026-12-04 · [Claude] polish and cleanup (America/Phoenix)

### Scope

Prove the app works on desktop and phone, fix what was broken, simplify, and
polish copy, number formats and the phone layout; rewrite the README with a
walkthrough and screenshots. Branch `polish/2026-12-cleanup` from `master`
`2880c0c`. No statistic, estimator, QC rule, schema or bundle changed; the
one workflow change makes every `setup-r` step resolve R packages from the
dated snapshot only.

### Commits

- `b3d6ff9` Leaflet console error: R leaflet rebuilds the map on every
  re-render and Leaflet 1.3.1's `remove()` left the 200 ms resize timer
  running, so a tab switch threw `_leaflet_pos` (seen on a 375 px phone and in
  WebKit). `leaflet_safe_remove()` in `global.R` clears the timer first.
- `0b9fc60` chart labels and legends: an HTML genus and sex key replaces a
  scrolling legend that hid the top genus, readable sex-split shares, and a
  note naming the yearly chart's 2018 (one night per bout) and 2024 (CO₂
  canisters) lines. PUUM's canister line moves from 2024 to mid-2022, as the
  science contract and the Pulse text say.
- `5f94c4b` phone layout: an icon-only help button, the hero links on one
  line, and under 520 px genus abbreviations on the most-active chart and
  short Swarm Board labels.
- `caab0aa` Overview: a species named once when it is both most active and
  most widespread, two repeated bullets dropped, shortcut cards on phones
  only, the data-quality table stacked on phones.
- `446e273` number formats (`fmt_index`, `share_lab`, `share_num` in
  `global.R`) and plain copy without em dashes. SRER's female share was shown
  as 100% while 8 of the sexed mosquitoes were male; it now reads 99.9%.
- `5113f02` dead code: `LIVE_FETCH`, `.NEON_PKG`, `DEMO_PATH`, `DEMO_META`,
  `load_demo()`, three unused helpers in `R/site_metadata.R`, unused `rv`
  state and about 5.7 KB of unused CSS. Each had no caller in a `git grep`;
  a full browser walk afterwards was clean.
- `5e37d72` Esri credits without the em dash, aligned climate controls,
  number-only right alignment in the search tables.
- `836032b`, `9bee32a` README, `assets/` screenshots, `.gitignore`.
- `1d1632d` the October refresh note corrected (below).
- `e13d9d1` first fix: `shiny@1.14.0` pinned in `ci.yml` and the refresh
  validator. Superseded by `754d202`.
- `3ea9c54` manifest promoted from CI run `47457839972` (see Manifest).
- `695f0d3` notes; `8fa1afb` (the lead) MIT license and a README License
  section.
- `754d202` the suite fix: `cran:` set to the 2026-07-15 snapshot on every
  `setup-r` step (`ci.yml`, the refresh producer and validator), the shiny pin
  removed, all three dependency cache keys rolled.
- `c89859c` manifest promoted byte for byte from CI run `47462427345`.
- The last commit updates these notes.

### Evidence (local, R 4.5.2 on macOS, port 7419, 2026-12-04)

- Playwright Chromium walk at 1440x900 and 375x812: SRER from the map popup,
  every tab, a Swarm Board pin opening the species profile, the QC inspector
  by keyboard, all 13 downloads non-empty (PDF and PNG headers checked), the
  climate controls, dark mode, help, PUUM by name, `?site=UNDE` and
  `?site=ABBY`: 0 console errors, 0 problems, no horizontal overflow, no
  zero-width widget. ABBY, BARR, UNDE and JORN cold-loaded on both sizes: clean.
- WebKit at 375x812: the same walk passes. Its one console entry, a
  `ResizeObserver loop completed` notice, also appears on `master`, where WebKit
  additionally throws the `_leaflet_pos` error this branch fixes.
- Gates: source parse, `node --check` on both scripts, the message-handler
  and cover checks, `bash -n` on the smoke script, `git diff --check`,
  `scripts/test_helpers.R`, `scripts/test_server_runtime.R` and the offline
  source step: all pass. `scripts/verify_bundle.R` passes every bundle check
  (47 files, 99,456 valid opportunities, 46,341 supported zeros, 183,419 catch
  rows, 3,343 held rows) and fails only on the manifest checksums of the five
  app files this branch edits, as expected before promotion. With the promoted
  manifest it passes in full ("OK: Mosquito release, opportunities, zeros,
  indexes, and manifest passed").

### Manifest

Local R differs from the pinned runtime, so `manifest.json` is not written
here; it is promoted from the validated `mosquito-manifest-<head>` artifact
that `ci.yml` uploads after every test passes.

- Run `47455362483` passed every test, but its artifact moved `shiny` from
  1.14.0 to 1.15.0 and added `watcher` 0.2.0: `setup-r` listed a live CRAN
  mirror beside the dated snapshot, and pak took CRAN's newest `shiny`
  (published 2026-11-20). That artifact was not promoted.
- A first fix pinned `shiny@1.14.0` (`e13d9d1`). Its artifact (run
  `47457839972`) kept the same 91 package versions, terra 1.8-50 and no
  neonUtilities, and changed the five edited files' checksums and `glue`'s
  `Built` line (Posit rebuilt that binary in the snapshot on 2026-12-01). It
  was promoted in `3ea9c54`.
- Following the suite ruling, `754d202` replaced the pin with `cran:` set to
  the snapshot on every `setup-r` step. Its run (`47462427345`) passed every
  test. Its artifact has the same 91 package versions and checksums and
  differs from `3ea9c54` only in pak's install metadata for plotly 4.12.0
  (`RemotePkgRef`, `RemotePkgPlatform`, `RemoteEtag`, `RemotePackaged`), so it
  was promoted byte for byte in `c89859c`.

### Refresh loop

The 2026-11-07 run built, validated and published; the November Saturdays
after it skipped by the calendar, as designed (run logs: "Saturday 2026-11-14
is week 2, not week 1", and so on). October's scheduled first-week run
(2026-10-04) skipped under the old Sunday cron and wall-clock gate that PR #13
replaced, but October's data were rebuilt by full dispatches on feature
branches (39186286496, 39729695797) that merged as PRs #14 and #18; the suite
probe counts only dispatches on `master`. The candidate on
`automation/mosquito-release-2026` adds a `data_through` column to
`data/source-receipt.csv` and that file's manifest checksum; no bundle bytes
change. Verdict: rebuild first. Its manifest records `glue`'s old binary build
and predates the snapshot fix, so its CI cannot pass now. A first-week run on
`master` before this branch merges republishes the receipt change with shiny
1.15.0 and `watcher` in the manifest, and the publisher labels a
manifest-only change "Provenance only" with no issue: do not merge that one.
After this branch merges, the next full run publishes a candidate that CI can
reproduce.

### Next action

The lead reviews the draft PR and merges it once CI is green on its final
head, ideally before the 2026-12-05 13:17 UTC run so that run publishes a
clean candidate; then `post-deploy.yml` confirms Connect serves the merged
revision. The waiting candidate is superseded by the next full run.

## 2026-12-04 · [Claude] suite `check` and `live` workflows (America/Phoenix)

Branch `ci/check-live` from `master` at `c203e62`. `ci.yml` and `post-deploy.yml` are replaced by
the suite's `check.yml` and `live.yml` and the shared `ci/` scripts. `check` keeps the app's tests
(`ci/test.sh`: message handlers, cover, helpers, `verify_bundle.R`, the SRER server render), starts
the app, and checks `manifest.json` in two parts: file checksums against the files, and package
names, versions and sources against what CI installs from the 2026-07-15 snapshot. The byte-exact
manifest gate, the artifact promotion and the OpenBLAS probe are gone. `live` runs
`scripts/post_deploy_smoke.sh` unchanged and opens "Production health: Mosquito Pulse live check
failed" on a failure. `refresh-data.yml`, the data and `manifest.json` are unchanged. Local proof:
`bash ci/local.sh` passed; the PR's `check` run is the CI proof.

## 2026-12-04 · [Claude] effort across years (America/Phoenix)

### Scope

The approved effort fixes from the effort audit (D1, D2, D5, D6, D7, D8, D9) and the
Atlas feed (D3, D4). Branch `effort/2026-12` from `master` `93a8835`. No site bundle
byte changes; `data/cross_site.rds` and `data/search_index.rds` were rebuilt from the
committed bundles and `data/annual_signals.rds` is new.

### Commits

- `4a71c5b` bundle contract v3: `season_phase`, the night, day and off-season split
  of `effort_week`, `pending_positive` and `trapType` in the producer;
  `mos_bundle_effort_fields()` derives the same fields from a v2 bundle.
- `80720cd` `mos_year_index()` (pooled and field-season night index, thin years,
  pending note), night ubiquity in `vector_board()`, and `R/sampling_notes.R`.
- `5295ba5` the yearly chart on the night index with marks, the effort captions, How
  this site was sampled, the search table without a raw total, and CSV columns.
- `8897d3d` search and cross-site indexes on night ubiquity.
- `895401d` `scripts/build_annual_signals.R` and `data/annual_signals.rds`.
- `5e49ff5` validator oracles and tests.
- `aefe8ef` the yearly chart labels and the effort table on a phone.
- `ac593b3` the feed meets `neon-annual-signals-v1`; `ci/test.sh` rebuilds and
  compares it.
- `810f94c` feed values and effort stored at 6 decimals. The first PR check rebuilt
  the feed on Linux and it was not identical to the Mac build (long double sums
  differ in the last bits; SJER's median night effort 111.45 printed as 111.4 on
  one and 111.5 on the other). The PR check then passed with an identical rebuild.

### Evidence

Run on this Mac, R 4.5.2, 2026-12-04, from the committed RELEASE-2026 bundles.
Reproduced from the audit: daytime 23% to 34% of trap-hours at 2018; OSBS pooled 471
to 447 and night 564 to 614; CPER 2018 off-season share 20.3%, pooled 9.95, night
19.38; ABBY 2023 46.3% of positives pending; 17 of 188 site-years in 2021 to 2024 at
20% or more pending; the 2015 site list. Small differences: post-2018
pooled-to-night median 0.750 (audit 0.758), median day/night rate ratio 0.26 (0.27),
KONZ 2018 field-season index 7.53 under the implemented season rule (7.67 under the
audit's proxy). The implemented `season_phase` matches a scratch classification on all
99,456 valid intervals, and the new `effort_week` reproduces the old columns at all 47
sites.

`bash ci/local.sh` passes: helpers, `verify_bundle.R`, the feed contract with an
identical rebuild, the server render, boot and the manifest. Browser check at 1440 and
390 px for SRER, HARV, CPER (and ABBY's pending star): no sideways page scroll, no
zero-width widget, no overlapping or clipped chart label, no console error.

### At the next refresh

The producer writes schema `mosquito-pulse-opportunity-v3` bundles (`season_phase`,
`trapType`, the `effort_week` split, `pending_positive`). The validator accepts v2 or
v3, checks a v3 bundle's season and split against its own oracle, rebuilds
`annual_signals.rds` and checks it against the contract.

### Next action

The lead reviews the draft PR and merges once `check` is green. After the merge, the
next full refresh publishes v3 bundles to `automation/mosquito-release-2026` for review.

## 2026-12-05 · [Claude] climate layer 2026-12-3 and steadied chart widths (America/Phoenix)

### Scope

The suite's shared climate layer moves from 2026-12-1 to 2026-12-3, and the charts
that read their own width stop redrawing on small width changes. Branch
`drivers/2026-12-3` from `master` `326219d`. No bundle, feed or index byte changes.

- `R/climate.R` (md5 `bb8fc3a7`), `data/driver_priors.csv` (`1d82047d`, version
  2026-12-3, 163 rows) and `scripts/test_climate.R` (`bd4ad47a`) are byte copies of
  the release. `data/climate.rds` was already the release file (`7996ccc3`).
- `ci/test.sh` runs `climate_ci_check("data", "terrestrial", "mosq_activity")` after
  the climate test: it stops when a climate file is missing, stale or not listed in
  `manifest.json`.
- The activity bars, the swarm board and the species year chart take a steadied
  width (`chart_widths`, `chart_width()`; the Small Mammal Tracker pattern, its pull
  request 111): a width is replaced only when it moves by 24 px or more, and a
  hidden chart keeps its last width.
- The one-click scatter under a short record says what the card says ("5 of 6 years
  so far.").

### Evidence

Run on this Mac, R 4.5.2, 2026-12-05. `BOOT_PORT=7415 bash ci/local.sh` passes,
including all 86 climate checks (5 skipped in an app copy) and the release check.

Cards against the live app (2026-12-1), computed from the committed feed with the
app's own call: all 47 caveats change wording (live prints "Suggestive, not settled.
p = …"; the no-clear-link caveat now says "yet" and the r the record needs). One tier
moves: CPER, supported to "Suggestive, not settled, because the expectation was
stated with low confidence: p under 0.001 for this one stated test and under 0.001
when all 3 seasonal drivers on this card are counted." BLAN and JERC end " Without
2018, r = +0.06." and " Without 2024, r = +0.36."; ABBY, WREF and PUUM say what they
wait for, and PUUM's reason is reworded.

Browser check at 1440 and 390 px for BLAN, JERC, CPER, SRER, LAJA and MLBS: the card
lines read as above, the longer BLAN and JERC caveats fit the 308 px card at 390 px
with nothing past its edge, no sideways page scroll, no zero-width widget and no
console error. Each steadied chart drew once on first load. Six 17 px width changes
after load redrew each of the three charts six times on `master` and not at all on
this branch (SRER and BLAN, both widths).

### At the next refresh

The validator removes only the named NEON outputs before it unpacks the producer's
tarball, keeps `data/climate.rds` and `data/driver_priors.csv` from the checkout,
lists them in the manifest it writes (`data/**`) and packages all of `data/`; the
publisher restores that package. Nothing to change.

### Next action

The lead reviews the draft PR and merges once `check` is green. After the merge,
confirm on the live app that the CPER card reads the capped suggestive line.

## 2026-12-05 · [Claude] a tab chosen at ready stays chosen, the picker after a deep link, the Explore popup (America/Phoenix)

### Scope

Branch `fix/ready-after-flush` from `master` `d0a9b40`. No bundle, feed, index,
statistic or copy changes.

- `ingest()` in `server.R` sends the count-up and `loadDone` (`list(ok = TRUE)`)
  from `session$onFlushed(once = TRUE)`, after the flush that carries
  `nav_select("tabs", "overview")`, the species picker update and the hero. Sent at
  once, "ready" reached the browser before that flush, and a tab chosen then was
  switched back to Overview when the flush landed. The refused loads still send
  their bare `loadDone` at once; they queue no tab switch.
- `animateCount()` in `www/app.js` no longer calls `smtLoadDone()`: the hero
  renders partway through that flush, before its tab switch.
- The `loadDone` handler focuses the hero band at once (`smtFocusHeroBand()`) and
  waits for the hero's next render only when the band is missing. With the move
  alone, focus stayed on the page body at 6 of 6 cold loads: the old handler waited
  for a hero render that had already happened.
- `kickMaps` also calls the `nationalPicker` widget's own `resize()` once the map
  has a width. After a `?site=` load the picker's render arrived while the map was
  hidden, Leaflet kept it back, and "change site" showed the zoom buttons with 0
  layers and 0 tiles.
- The picker popup's Explore link closes its popup before it starts the load, as
  Water Chemistry's does. The popup stayed open behind the loaded site and was open
  again on "change site".
- `scripts/check_tab_after_load.mjs` is new. It opens `?site=<SITE>`, clicks Pulse
  right after the app's ready routine runs, and requires Pulse to still be open 2 s
  later with the hero showing the site (exit 0 kept, 1 switched back or ready
  before the hero, 2 could not run). `scripts/test_ui_contracts.R`, run by
  `ci/test.sh`, checks the two ready messages inside `session$onFlushed()`, the
  refused loads' bare `loadDone` outside it, one `smtLoadDone()` caller (the
  `loadDone` handler, which focuses the band), the picker `resize()` in `kickMaps`
  and the popup close. Six of its seven checks fail on `master`; the seventh, the
  refused loads, holds on both.

### Evidence

Run on this Mac, R 4.5.2, shiny 1.14.0, Playwright 1.62.1 Chromium, 2026-12-05,
against the app on port 7436: `master` from a `git archive` of `d0a9b40`, the branch
from a `git archive` of `e7b92e7`. Requests to neonscience.org were refused; none
were made.

| Measure | `master` | branch |
| --- | --- | --- |
| Tab kept at ready, cold (`?site=` SRER, HARV, KONZ, 3 runs each) | 0 of 9 | 9 of 9 |
| Tab kept at ready, in-session (change site, popup Explore to HARV, KONZ, SRER) | 0 of 3 | 3 of 3 |
| Ready before the hero showed the site | 12 of 12 | 0 of 12 |
| `scripts/check_tab_after_load.mjs` (SRER, JORN, MOAB, HARV, KONZ) | exit 1, 5 switched back | exit 0 |
| Picker after a `?site=SRER` load and change site, 1440 and 390 px | 0 layers, 0 tiles, 0 sites | 51 layers, 47 sites, 12 and 4 tiles |
| Explore popup after the load, then after change site | open, then open and visible | closed, then closed |

- Ready came a median 186 ms after page start on `master` (164 to 664) and 274 ms
  on the branch (225 to 823), after the hero's value (median 261 ms). In-session it
  came 51 to 80 ms after Explore on `master` and 121 to 149 ms on the branch.
- On both, at 1440 and 390 px, cold (SRER, HARV, KONZ) and in-session (SRER, HARV,
  KONZ from the picker): the count-ups reach their targets (4 of 4 at each load),
  the hero band takes focus, the page is at the top, `?site=` names the site, and
  the console has no errors. On `master` the in-session switches had to start from
  the bare URL, because its picker was blank after a deep link.
- The local app serves the `neon-app-revision` meta equal to the md5 of
  `manifest.json` (`2a65cc34`), `<title>NEON Mosquito Pulse</title>` and
  `<html lang="en">`, the markers `scripts/post_deploy_smoke.sh` reads.
- `BOOT_PORT=7436 bash ci/local.sh` passes. `node ci/manifest.mjs fix` updated the
  checksums of `server.R` and `www/app.js`.

### Not verified

WebKit and Firefox; the deployed app (after the merge, `live` on the merge commit);
the package half of the manifest check, which only CI runs. The browser check
needs a running app and Playwright, and no CI job runs it.

### Residual risk

- The site is called ready about 90 ms later than before, after the hero it
  announces.
- On a cold `?site=` load `shinyjs::show()` reveals the tabs 48 to 128 ms before
  the flush lands; a click in that gap, before ready, is still switched back. The
  tab is already Overview on a cold load, and a load from the picker keeps the
  opaque overlay up until ready.
- Only Explore closes its popup. A popup opened and left open while a site loads
  from the list or by name stays open and shows again on "change site" (measured:
  SRER's popup, HARV from the list). Closing the picker's popup in the `kickMaps`
  handler would cover every path.

### Next action

The lead reviews the draft PR and merges once `check` is green, with no refresh run
in progress. After the merge, `live` on the merge commit.

## 2026-12-06 · [Claude] a picker popup left open during a list load no longer returns (America/Phoenix)

### Scope

Branch `fix/popup-close-on-kick` from `master` `649f209`. No bundle, feed, index,
statistic or copy changes.

- The `kickMaps` handler in `www/app.js` closes any open picker popup once, before
  its timed resize kicks. A popup opened on the picker and left open while a site
  loaded from the browse list or a search link stayed open behind the hidden
  picker and showed again on "change site". The close runs once, not inside the
  repeated `kick()`, so a popup the person opens in the next second stays open.
- `scripts/test_ui_contracts.R` requires that close in the handler, before and
  outside `kick()`; it fails on `master` and with the close moved inside `kick()`.
- `scripts/check_tab_after_load.mjs` gains a last check: open SRER's popup, load
  JORN from the browse list, press Change site, and require no open popup.

### Evidence

R 4.5.2, Playwright 1.62.1 Chromium, this Mac, port 7436, `master` `649f209`
against this branch.

| Measure | master | branch |
| --- | --- | --- |
| Popup left open during a list load shows again on Change site | 4 of 4 (3 runs, SRER then HARV; the check, SRER then JORN) | 0 of 4 |
| `check_tab_after_load.mjs` | exit 1 (tabs 5 of 5 kept, popup check failed) | exit 0 |
| A popup opened 300 ms after Change site is still open 1.5 s later | not measured (the left-over popup was in the way) | 3 of 3 |
| Page errors | 0 | 0 |

`BOOT_PORT=7436 bash ci/local.sh` passes. `node ci/manifest.mjs fix` updated the
checksum of `www/app.js`.

### Not verified

WebKit and Firefox; the deployed app (after the merge, `live` on the merge commit).
The browser check needs a running app and Playwright, and no CI job runs it.

### Next action

The lead reviews the draft PR and merges once `check` is green, with no refresh run
in progress.

## 2026-12-06 · [Claude] the overlay's 5 s lift is stored, and its note is reset at each start (America/Phoenix)

### Scope

Branch `fix/overlay-timer` from `master` `aa0426a`. No bundle, feed, index or
statistic changes.

- `smtLoadStart()` in `www/app.js`: the 5 s lift inside the 90 s safety net was a
  bare `setTimeout(smtLoadDone, 5000)`, not stored in `smtSafetyTimer`, so neither
  `smtLoadDone()` nor the next `smtLoadStart()` could clear it, and a load started
  inside those 5 s had its overlay closed by the earlier load's lift. It is now
  `smtSafetyTimer = setTimeout(smtLoadDone, 5000)`, as in Small Mammal (PR 115).
- The same function now keeps the overlay note's own text ("Loading the charts and
  maps for this site.", from `ui.R`) in `data-base` on its first run and puts it
  back at every start, before it sets the timer, as Plant Phenology does. Before,
  after one 90 s note every later load in the session opened with "This site is
  taking longer than usual..." from its first second.
- `scripts/test_ui_contracts.R` gains section 5, two checks: every timer
  `smtLoadStart()` sets is stored in `smtSafetyTimer`, the one timed lift is
  `smtSafetyTimer = setTimeout(smtLoadDone, 5000)`, and both functions clear the
  timer first; and `smtLoadStart()` puts the note back before it sets the timer.
  Both fail on `master` (the new script run in a `git archive` of `aa0426a`; this
  script reports every failure, and both were listed).
- `scripts/check_tab_after_load.mjs` gains the safety net on Playwright's clock, at
  1440 and 390 px: up at 89 s with the page's note and at 91 s with the 90 s note,
  down by 96 s; then a second start 92 s into a first one, right after a `loadDone`
  and with none between, must open with the page's note and still be up 10 s later.

### Evidence

R 4.5.2, Playwright 1.62.1 Chromium 151, this Mac, 2026-12-06, a `git archive` of
`master` `aa0426a` on port 7717 against this branch on 7718, requests to
neonscience.org refused.

| Measure | master | branch |
| --- | --- | --- |
| Sites that keep the chosen tab, hero in place at ready (SRER, JORN, MOAB, HARV, KONZ) | 5 of 5 | 5 of 5 |
| Popup check | ok | ok |
| Safety-net checks passed (1440 and 390 px) | 8 of 16 | 16 of 16 |
| A second start 92 s into a first (with or without a `loadDone` between) | up, the 90 s note | up, the page's note |
| The same start 10 s later | down (the first load's lift closed it) | up, the page's note |
| Cold `?site=SRER`, console errors at 1440 and 390 px | 0 | 0 |

`BOOT_PORT=7724 bash ci/local.sh` passes. `node ci/manifest.mjs fix` updated the
checksum of `www/app.js`.

### Not verified

WebKit and Firefox; a real phone; the deployed app (after the merge, `live` on the
merge commit); a real slow load (the check calls `smtLoadStart()` with no load
behind it).

### Next action

The lead reviews the draft PR and merges once `check` is green, with no refresh run
in progress.

## 2026-12-06 · [Claude] observer priorities and the phone first session in CI (America/Phoenix)

### Scope

Branch `ci/setter-priority-guard` from `master` `aa0426a`. Only `ci/`,
`.github/workflows/check.yml` and this file change. No app code, bundle, feed,
statistic or copy changes.

- The suite CI template, synced with `neon-ci-sync.mjs --write`, adds
  `ci/setter-priority.R`. `ci/parse.R` runs it in `check` and in `ci/local.sh`.
  It fails when an observer at priority 0 sets a value that an output reads
  beside the observer's own trigger: Shiny 1.14's browser can then refuse the
  whole update on a phone and keep the old site on screen.
- `ci/phone.mjs` is the phone first session. `ci/local.sh` runs it after the app
  starts, only when Playwright can be imported: a fresh app, 390 px with touch,
  `?site=SRER`, then HARV through the national picker. It fails on a refused
  update or a hero band that does not name HARV. `check` and `live` do not run it.
- `ci/setter-priority.allow` starts empty and belongs to this app.
- `ci/app.conf` gains `PHONE_SITES="SRER HARV"` and
  `PHONE_PICKER="map #nationalPicker"`.

### Evidence

R 4.5.2, shiny 1.14.0, Playwright 1.62.1 Chromium, this Mac.

| Measure | Result |
| --- | --- |
| `ci/setter-priority.R` on this branch | 23 observers in 10 R files, none flagged |
| A scratch copy with a priority-0 setter added at `server.R:340` (`observeEvent(input$stateSel, ...)` setting `rv$label`, and an output reading both) | the check exits 1 and names `server.R:340`, the trigger, `rv$label` and the output; `ci/local.sh` stops at the parse step. With `priority = 100` it passes |
| `BOOT_PORT=7611 bash ci/local.sh`, Playwright importable | passes in 21 s; the band named HARV about 200 ms after Explore |
| `NODE_PATH=/nonexistent BOOT_PORT=7621 bash ci/local.sh` | passes in 14 s; the phone check prints one skip line |
| `ci/phone.mjs` on Water Chemistry `2d470dd`, the revision that shipped the bug | fails 2 of 2: "unexpected state" on `map_hint`, the band keeps SYCA |
| The same on Water Chemistry `0adbb69`, the fix | passes 2 of 2 |

The first version of the phone check read the band's own box and reported the
band hidden. Here `#heroStats` is `display: contents`, with no box of its own.
The check now counts a `display: contents` band as shown when a child is.

`node ci/manifest.mjs check` passes: no published file changed.

### Not verified

WebKit and Firefox; a phone session against the deployed app (no `live` script
here drives a browser).

### Next action

The lead reviews the template change in the suite repo first. This pull request
stays a draft until that change merges; L17 compares these copies with the
merged template.

## 2026-12-06 · [Claude] climate layer 2026-12-4, statistics kept on one line, focus left with a person in use (America/Phoenix)

### Scope

Branch `layer/2026-12-4` from `master` `003f40a`. No bundle, feed, index or
statistic changes. The release rewords table text only (no tier or number moves),
and no Mosquito card line changes wording.

- `R/climate.R` (md5 `e30e92d5`), `data/driver_priors.csv` (`97cccfda`, version
  2026-12-4, 163 rows) and `scripts/test_climate.R` (`14b198e3`) are byte copies of
  the release; each md5 matches SYNC.md section 1. `data/climate.rds` is unchanged
  (`7996ccc3`). No Mosquito file pins the table version.
- `server.R` passes the card's text through `climate_nbsp()` where it becomes HTML:
  the setting, driver and caveat lines (`:98-100`), the detail's "in context"
  sentence (`:156`) and the detail's setting line (`:175`). Not the "Why this
  driver" line (`:176`). The call puts a no-break space on each side of the "=" in
  "r = " and "p = " and between a number and "°C", so a narrow screen keeps a
  statistic on one line with its value. No statistic of the app's own is wrapped:
  the cross-site Spearman ρ is a plotly annotation, and the app writes its
  temperatures with no space before "°C".
- `smtFocusHeroBand()` in `www/app.js` is Small Mammal's
  (`NEON-Small-Mammal-Tracker-App@3bfea15`, cited in the comment above it). A
  person on a visible control outside the splash and the map popup keeps their
  focus and their place. Otherwise a running scroll stops, the band takes focus
  with `preventScroll`, and the page goes to the top only when the band's top is
  off screen. `smtScrollToHero()`, which sent every successful load to the top, is
  gone with its call in the `loadDone` handler.
- `scripts/test_ui_contracts.R` gains sections 6 and 7. Section 6: the three card
  lines, the "in context" sentence and the detail's setting line call
  `climate_nbsp()`, and the "Why this driver" line does not. Section 7: inside
  `smtFocusHeroBand()` the guard, the scroll stop, the read of the band's top,
  `tabindex`, `focus({ preventScroll: true })` and the off-screen test come in that
  order with exactly two `scrollTo(` calls, and the `loadDone` handler holds no
  scroll of its own.

### Evidence

R 4.5.2, shiny 1.14.0, Playwright 1.62.1 Chromium, this Mac, 2026-12-06, a `git
archive` of `master` `003f40a` against this branch, requests to neonscience.org
refused.

The new `scripts/test_ui_contracts.R`, run in the `master` archive, fails 5 checks:
3 in section 6 and 2 in section 7. Eleven copies of this branch with one change
each fail only the matching check: the driver line, the "in context" sentence or
the detail's setting line left unwrapped; the "Why this driver" line wrapped; no
guard; a guard that does not except the splash; no scroll stop; no
`preventScroll`; no `tabindex`; the top every time; a `loadDone` handler that
scrolls. The unchanged copy passes.

Card statistics at SRER and HARV on the Pulse tab. A statistic is "r =" or "p ="
with its value, or a number with "°C"; it breaks when a DOM Range from the letter
to the end of the value has line boxes at more than one height
(`getClientRects()`).

| Measure | `master` | branch |
| --- | --- | --- |
| 375 px, statistics broken from their value | 0 of 5 (on 3 lines) | 0 of 5 |
| 1440 px | 0 of 5 | 0 of 5 |
| 320 to 430 px in 1 px steps, widths with a break: SRER ("r = +0.83", "p = 0.029") | 29 of 111, 43 breaks | 0 |
| The same, HARV ("r = +0.52", "p = 0.14", "r = ±0.64") | 34 of 111, 42 breaks | 0 |
| Statistics holding a no-break space, both widths | 0 of 10 | 10 of 10 |
| Console or page errors | 0 | 0 |

The detail at both sites holds no statistic.

| `document.activeElement` after ready, 390 and 1440 px | `master` | branch |
| --- | --- | --- |
| Cold `?site=SRER` | hero band, its top at 119 and 121 px | the same |
| In-session switch to HARV from the picker popup (page at 1,067 and 876 px at Explore) | hero band, page at the top | hero band, page at the top |
| In-session switch to SRER, the How it works button (`#help`) focused after Explore, before ready | hero band | `#help` |
| Cold `?site=SRER`, `#help` focused at `DOMContentLoaded`, before ready | hero band | `#help` |
| Console or page errors | 0 | 0 |

The page ends at the top in every case on both. In the two `#help` cases on the
branch `smtFocusHeroBand()` returns before any scroll; `#help` sits in the top
bar, which does not stay fixed, so the page is at the top once it has focus.

- `scripts/check_tab_after_load.mjs` against this branch: 5 of 5 sites keep the
  chosen tab with the hero in place at ready (SRER, JORN, MOAB, HARV, KONZ), the
  popup check passes, and 16 of 16 safety-net checks pass; exit 0.
- `Rscript --vanilla ci/parse.R` prints "setters ok: 23 observers in 10 R files".
  `ci/setter-priority.allow` has no entries, and the 15 shared CI files equal the
  template at TG-Data-Apps `990deec`.
- `node ci/manifest.mjs fix` updated four checksums: `R/climate.R`,
  `data/driver_priors.csv`, `server.R` and `www/app.js`.
- `BOOT_PORT=7871 bash ci/local.sh` passes in 22 s: all 90 climate checks (6
  skipped in an app copy), and "phone ok: ?site=SRER, then HARV through the picker,
  at 390 px; the band named HARV 208 ms after Explore; no update refused".
- With `NODE_PATH=/nonexistent` it passes in 16 s, and the phone check prints one
  skip line.

### Not verified

WebKit and Firefox; a real phone; the deployed app (after the merge, `live` on the
merge commit); a card that prints a "°C" value (SRER and HARV hold r and p only);
the focus cases from a keyboard (the probe placed focus with `focus()` and pressed
Explore with a mouse click). The focus measurement is a scratch script, and no
check in this repo runs it.

### Next action

The lead reviews the draft PR and merges once `check` is green, with no refresh run
in progress. Left as found: line 819 of this file is a leftover `||||||| aa0426a`
line from the merge `4187c3a`; deleting that line is the fix.

## 2026-12-09 · [Claude] keyboard focus returns to the control that opened a dialog (America/Phoenix)

`www/dialog-focus.js`, the shared suite block, version 4 (md5 `8f62d373fa194fc91c31a124a2ef33ed`, 3,865 bytes, not edited), loads in the `ui.R` head right after `pincards.js` with the same `asset_url()` cache busting; `ci/phone.mjs` checks it on the openers named in `ci/app.conf` `DIALOG_OPENERS` (`#help`, and `#climDetail` on The Pulse tab) and fails on `b146bd9` with focus on `BODY`.
`ci/phone.mjs` (template version 2, md5 `e36cabf38645d40ddc859727a9320336`) and `ci/README.md` (md5 `c436f91815cd881c7283105026b12142`) are the suite template versions (TG-Data-Apps `.claude/neon/ci-template`); with `DIALOG_OPENERS` unset the dialog check does nothing.
`scripts/check_tab_after_load.mjs` also checks the app's one dialog chain (About this site, then How this site was sampled from inside it, then Escape) at 1440 and 390 px: body `overflow` and `padding-right` empty, an 800 px wheel moves the page 800 px, focus on the About link; on `b146bd9` they are `hidden` and `24px`, the wheel moves 0 px and focus is on `BODY`.
No dialog here opens from a chart or map mark: a marker opens a Leaflet popup, and the dialogs open from a link or a button. With a mouse, after keyboard focus on an unrelated control and a scroll down (How this site was sampled on The Pulse, About this site from the marker and its popup link), the scroll stays put and focus does not go back to that control, at 1440 and 390 px in Chromium and WebKit; WebKit gives focus to `#main-content` or the map container, the nearest focusable parent of what was clicked.

## 2026-12-09 · [Claude] a Culex share resting on fewer than 30 mosquitoes identified is thin (America/Phoenix)

`scripts/build_annual_signals.R` marks a `mosq_culex_share` row thin when the share rests on fewer than 30 mosquitoes identified that year: each target record's whole-trap `count` divided by its `expansionFactor` (`CULEX_SHARE_FLOOR` and `culex_share_support()` in `R/mos_helpers.R`). The value stays; the note gains "thin: share rests on 6 mosquitoes (needs 30)", "1 mosquito" in the singular, after any other note; a year with no catch keeps only "no catch this year". In RELEASE-2026 every year under 30 has an expansion factor of 1, so the scaled count would give the same rows; the two counts part at higher numbers (SRER 2020: 42 identified, 2,040 scaled).
`data/annual_signals.rds` (md5 `bb29676e6a12c82809a59e530ad9a20b`, three builds with the same bytes) against `b146bd9`: 20 share rows change `note` and 4 of them `thin` (STER 2020, PUUM 2019, PUUM 2020, RMNP 2020); `value`, `effort`, `unit` and every other signal's rows are unchanged, the 5 no-catch rows too; the `thin_rule` attribute gains one sentence. No app view shows a yearly share (`global.R` reads only the night activity rows), so the app is unchanged.
Checks: `scripts/test_annual_signals.R` check 9 (STER 2020's share thin with its note and its activity rows not thin, JORN 2020 in the singular, the no-catch rows, no other signal with the clause), `scripts/test_helpers.R` (58 caught at expansion 2 are 29 identified and thin, 30 are not, 1 reads in the singular), and the `scripts/verify_bundle.R` oracle, which recounts the identified number as count × proportionIdentified. Copied beside a `b146bd9` archive each fails: the feed test on STER 2020, the helper test with `culex_share_support` missing, the oracle with "Culex share thin flag differs from the oracle".

## 2026-12-15 · [Claude] climate layer 2026-12-15; card statistics checked at 320, 375 and 390 px (America/Phoenix)

Branch `fix/stat-line-breaks` from `master` `4804681`, for a draft pull request. `R/climate.R` (md5 `846fe21e1f6d1747f0d8a24e6c3075b3`) and `scripts/test_climate.R` (md5 `7d518b0a49ecb30d2ce8183a36164d7d`) are copied unedited from the 2026-12-15 layer, and `node ci/manifest.mjs fix` moved the one checksum. `climate_nbsp()` now also binds <, >, ≤ and ≥ and their HTML names beside r and p. The driver table stays 2026-12-4; no number or card line changes. The climate test passes 91 checks with 6 skipped. `server.R` is unchanged: every line on the page that holds an r or p statistic already passes through `climate_nbsp()`.

### Measured

This Mac, R 4.5.2, Playwright 1.62.1 Chromium, 2026-12-15, a `git archive` of `master` against this branch, no NEON token, outside HTTP refused. Each site opened from `?site=` with phone emulation; every tab shown in turn, then How it works and the driver dialog opened. A statistic is r or p, a sign and a value; it splits when the DOM Range from its letter to the end of its value has client rects on more than one line.

| | `master` | branch |
| --- | --- | --- |
| r and p statistics at 320, 375 and 390 px (SRER, CPER, OSBS) | 18, 0 split | 18, 0 split |
| The Pulse tab at every width from 320 to 440 px, step 2 | 366 statistic-widths, 0 split | 366, 0 split |
| statistics in a dialog, another tab or a note | none | none |
| console errors | 0 | 0 |

### Found, not changed

CPER's caveat says "p under 0.001", the layer's own wording for a p below 0.001. `climate_nbsp()` leaves "p under" alone by design (its test says so), so the line passes through it and still breaks after the "p" at 320 px (12 of 61 widths from 320 to 440 px: 320 to 324 and 410 to 426), on `master` and on this branch alike. A wrap in the app cannot keep it together; the fix belongs in the layer. It is reported to the lead and not changed here. No other site in this app prints "p under".

### Local

`BOOT_PORT=8514 bash ci/local.sh` passes with Playwright ("phone ok: ?site=SRER, then HARV through the picker, at 390 px; the band named HARV 209 ms after Explore; focus went back to #help, #climDetail after Escape and Close at 1440 px and to #help at 390 px; no update refused").

### Not verified

WebKit and Firefox; a real phone; the deployed app (after the merge, `live` on the merge commit).
