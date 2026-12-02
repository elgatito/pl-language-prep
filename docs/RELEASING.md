# Releasing

## One-time setup

1. **Pages**: Settings → Pages → Source: **GitHub Actions**. The site (`site/`) then deploys on every push to `main` that touches `site/**`, at https://elgatito.github.io/pl-language-prep/. It reads the latest release when a visitor opens it, so releases do not redeploy it.
2. **Android signing** (without it the APK is signed with the debug key and a workflow warning is shown; such an APK cannot be updated in place over a differently signed one, so set this up before the first public release).

   ```sh
   keytool -genkeypair -v -keystore release.keystore -alias plprep \
     -keyalg RSA -keysize 2048 -validity 10000
   base64 -w0 release.keystore   # macOS: base64 -i release.keystore
   ```

   Add four repository secrets (Settings → Secrets and variables → Actions): `ANDROID_KEYSTORE_BASE64` (the base64 output), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` (`plprep` above), `ANDROID_KEY_PASSWORD`. Keep the keystore backed up and out of git: losing it means users must uninstall to update.

## Cut a release

```sh
git tag v0.1.0 && git push origin v0.1.0
```

`release.yml` builds Android (a universal APK plus one per CPU: arm64-v8a, armeabi-v7a, x86_64), Windows and Linux, then creates the GitHub release with generated notes and `SHA256SUMS.txt`. The tag gives the app version (`v0.1.0` → `0.1.0`) and the run number gives the build number. Releases are not marked pre-release, so GitHub's "latest release" (used by the site and the Windows one-liner) always points to the newest build. If a run fails before the release job, fix it and push a new tag (or delete the tag and re-push it).

## Verify a download

Put the file and `SHA256SUMS.txt` in one folder:

```sh
sha256sum --ignore-missing -c SHA256SUMS.txt     # Linux
shasum -a 256 -c SHA256SUMS.txt                  # macOS
```

On Windows: `Get-FileHash <file>` and compare with the matching line.
