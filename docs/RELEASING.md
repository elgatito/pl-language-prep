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

3. **Windows MSIX signing** (optional). An MSIX installs only if its signature chains to a certificate the user's PC trusts, so without these secrets the workflow prints a warning and ships only the zip. Add `WINDOWS_CERT_BASE64` (base64 of a `.pfx`) and `WINDOWS_CERT_PASSWORD`. The package publisher is taken from the certificate subject. For testing, make a self-signed one (PowerShell, as the user who will build):

   ```powershell
   $c = New-SelfSignedCertificate -Type Custom -Subject "CN=PL Test Preparation" -KeyUsage DigitalSignature `
     -FriendlyName "PL Test Preparation" -CertStoreLocation Cert:\CurrentUser\My `
     -TextExtension @("2.5.29.37={text}1.3.6.1.5.5.7.3.3", "2.5.29.19={text}")
   Export-PfxCertificate -Cert $c -FilePath plprep.pfx -Password (Read-Host -AsSecureString "Password")
   Export-Certificate -Cert $c -FilePath plprep.cer
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("plprep.pfx"))   # -> WINDOWS_CERT_BASE64
   ```

   A self-signed certificate is not trusted by anyone else's PC (and a public CA code-signing certificate costs money); see "Installing the MSIX".

## Installing the MSIX

Windows must trust the signing certificate first. Publish the public `plprep.cer` (never the `.pfx`) next to the release, then on the target PC, in an **administrator** PowerShell:

```powershell
Import-Certificate -FilePath plprep.cer -CertStoreLocation Cert:\LocalMachine\TrustedPeople
```

Then double-click the `.msix` (or `Add-AppxPackage pl-test-prep-<v>-windows-x64.msix`). Trusting a certificate lets its owner sign software for that PC: only do it for a certificate you made yourself. Remove it later in `certlm.msc`, Trusted People. The zip needs none of this.

## Linux AppImage

`linux/packaging/build-appimage.sh` wraps the Flutter bundle with appimagetool 1.9.1 and type2-runtime 20251108 (both pinned by sha256 in the script; bump the version and hash together). Try it locally with `./docker/build.sh appimage` (output: `build/dist/`). It is built on the CI runner's Ubuntu, so it needs a glibc at least that new. Not bundled, install on the system: GTK 3, libsecret with a keyring, `parecord` and `ffmpeg` (recording), an XDG desktop portal (file dialogs). Debian/Ubuntu: `sudo apt install libgtk-3-0 libsecret-1-0 pulseaudio-utils ffmpeg xdg-desktop-portal-gtk`. The AppImage has no AppStream metadata and does not self-update.

## Cut a release

```sh
git tag v0.1.0 && git push origin v0.1.0
```

`release.yml` builds Android (a universal APK plus one per CPU: arm64-v8a, armeabi-v7a, x86_64), Windows (zip, plus an MSIX when the signing secrets exist) and Linux (tar.gz and AppImage), then creates the GitHub release with generated notes and `SHA256SUMS.txt`. The tag gives the app version (`v0.1.0` → `0.1.0`) and the run number gives the build number. Releases are not marked pre-release, so GitHub's "latest release" (used by the site and the Windows one-liner) always points to the newest build. If a run fails before the release job, fix it and push a new tag (or delete the tag and re-push it).

## Verify a download

Put the file and `SHA256SUMS.txt` in one folder:

```sh
sha256sum --ignore-missing -c SHA256SUMS.txt     # Linux
shasum -a 256 -c SHA256SUMS.txt                  # macOS
```

On Windows: `Get-FileHash <file>` and compare with the matching line.
