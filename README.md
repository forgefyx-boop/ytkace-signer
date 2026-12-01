# YTKACE Signer

An iPhone-first installable web app for keeping track of IPA files and preparing a safe signing workflow.

## Deploy to Netlify
1. Connect this GitHub repository to Netlify.
2. Set the publish directory to `.`.
3. Deploy. No build command is needed.

## Current features
- Installable progressive web app (PWA).
- Offline app shell.
- Import an IPA and keep it in this browser's local storage (IndexedDB).
- Remove the locally stored IPA.

## Important signing limits
This first version does **not** sign or install IPA files. A website cannot create a valid Apple signature by itself. Signing needs a valid certificate, private key, and provisioning profile. A free Apple ID's provisioning limits still apply, and iOS does not allow a website to run a reliable always-on background refresh task.

Do not upload Apple passwords, private keys, certificates, or provisioning profiles to a public website. A later signing service must be designed with secure secret storage and a trusted signing host.

The IPA is stored only in the current browser on the current device. Clearing Safari website data may remove it. Large files may exceed available browser storage.
