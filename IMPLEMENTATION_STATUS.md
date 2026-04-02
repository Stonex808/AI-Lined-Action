# ArtRefAI On-Device Integration Status

## Current blocker

The environment cannot access required external hosts (Google Drive and GitHub), so the source project zip and stable-diffusion.cpp cannot be downloaded.

### Observed errors

- `curl`: `CONNECT tunnel failed, response 403` for Google Drive
- `git ls-remote`: `CONNECT tunnel failed, response 403` for GitHub

## What was prepared in this repo

- A reproducible automation script at `scripts/bootstrap_artrefai.sh` implementing the full requested integration workflow end-to-end:
  - Download + validate ArtRefAI zip from Google Drive
  - Import project into this git repo
  - Install Android SDK/NDK tooling
  - Build `stable-diffusion.cpp` for Android arm64
  - Copy `.so` + header into Android app
  - Build APK and export to `/mnt/user-data/outputs/ArtRefAI-on-device.apk`

## Next action once egress is enabled

Run:

```bash
cd /workspace/AI-Lined-Action
./scripts/bootstrap_artrefai.sh
```

Then proceed with the code-level integration commits described in the plan.
