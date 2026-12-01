# YTKACE Signer

An iPhone-first PWA for keeping IPA files, with a separate macOS signing workflow.

## Deploy the website
1. Connect this GitHub repository to Netlify.
2. Set the publish directory to `.`.
3. Deploy. No build command is needed.

## Signing engine
The `Sign IPA` GitHub Actions workflow runs on a macOS runner. It downloads an IPA from a direct HTTPS link, imports your signing certificate into a temporary keychain, applies your provisioning profile, signs the app bundle, checks the signature, and uploads the signed IPA as a short-lived artifact.

Before using it, follow [SIGNING-SETUP.md](SIGNING-SETUP.md) to add the three required GitHub Actions secrets. Then open the repository's Actions tab, choose **Sign IPA**, and run it with a direct HTTPS IPA link.

## Current limits
- The website's local IPA library is separate from the signing workflow. The IPA must be reachable by the GitHub runner through a direct HTTPS link.
- The signed IPA is downloaded from the completed GitHub Actions run; it is not automatically sent to the PWA or installed on the iPhone.
- The workflow does not renew certificates or provisioning profiles.
- iOS does not allow this website to run a reliable always-on background refresh task.
- Some apps need special entitlements or extra signing steps. This general workflow may not support every IPA. A successful workflow is not proof that the app will install or run on a device.

Never add Apple ID passwords, P12 files, private keys, or provisioning profiles to the repository or website. Store signing values only as private GitHub Actions secrets.
