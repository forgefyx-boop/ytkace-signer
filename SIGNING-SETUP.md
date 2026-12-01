# Configure the YTKACE IPA signing workflow

The signer runs on a GitHub-hosted macOS runner. Netlify only hosts the PWA; it does not receive your signing secrets.

## 1. Prepare signing files

You need:
- An Apple code-signing certificate exported as a password-protected `.p12` file, including its private key.
- A provisioning profile (`.mobileprovision`) that matches the app's bundle ID and signing team.
- The password used to export the P12 file.

A free Apple Developer account may create profiles with short expiry and device limits. Paid membership does not remove all Apple signing rules.

## 2. Add GitHub Actions secrets

Open the repository on GitHub, then go to **Settings → Secrets and variables → Actions → New repository secret**.

Add these exact secrets:

| Secret name | Value |
| --- | --- |
| `CERTIFICATE_P12_BASE64` | Base64 text of your P12 file |
| `CERTIFICATE_PASSWORD` | The P12 export password |
| `PROVISIONING_PROFILE_BASE64` | Base64 text of your mobileprovision file |

To make the Base64 values on a Mac, run `base64 -i file.p12 | tr -d '\\n'` and `base64 -i profile.mobileprovision | tr -d '\\n'`. On Linux, use `base64 -w 0 file.p12`.

Never commit these files or values to the repository, paste them into the website, or share them in chat. Anyone with the P12 and its password may be able to sign apps as you.

## 3. Run a signing job

1. Open the repository's **Actions** tab.
2. Select **Sign IPA**.
3. Choose **Run workflow**.
4. Enter a direct HTTPS download link to your IPA.
5. Start the workflow and wait for it to finish.
6. Open the completed run and download the `signed-ipa` artifact.

The IPA URL must be reachable by GitHub's runner without signing in. Do not use a link that contains private tokens or passwords.

## Limits and safety

- This workflow does not ask for your Apple ID password.
- It does not install the IPA on your iPhone.
- It does not renew certificates or provisioning profiles.
- It cannot run in the background on your iPhone.
- The signed artifact is kept by GitHub for 3 days.
- Some apps need special entitlements, extensions, or app-specific signing steps. This general re-signing script may not support every IPA. Check the workflow log and test the signed app on a device.
- GitHub-hosted macOS minutes and artifact limits depend on your GitHub plan.

The first run may fail if the certificate, profile, bundle ID, or app entitlements do not match. Do not weaken signing checks to hide those errors.
