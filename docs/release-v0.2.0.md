# QCI Lens v0.2.0 — Experimental Preview

**Draft release notes — not a published binary release.**

A focused, open-source iOS cellular QoS observer. Attempts live read-only observation, presents uplink/downlink system-reported classes and per-flow details, and supports manual import and local structured history.

- Minimum intended target: iOS 16.
- License: GPL-3.0-only.
- Builds: https://github.com/yind473-wq/QCILens/actions/workflows/build-ipa.yml

## Release gates

- [ ] Parser tests pass on CI.
- [ ] Device SDK build succeeds and IPA artifact exists.
- [ ] Record the build commit and SHA-256 of the IPA.
- [ ] Confirm the IPA is labeled unsigned; do not promise direct installation.
- [ ] Perform a legitimately signed physical-device smoke test, or explicitly mark live detection unverified.
- [ ] Create a GitHub prerelease, attach the verified artifact, and publish these notes with actual results.

Known limitations: private iOS API, variable availability, no App Store claim, no guaranteed QCI/5QI equivalence or subscription priority inference. No screenshot or compatibility claims without real evidence.
