# StudyDesk · Firebase, Cloudinary and tutor handoff

**What exists:** Firebase Functions v2 code and automated tests for owner-only PDF backup and opt-in Gemini explanations. No account, API secret, data upload, cloud deployment, Flutter sign-in or push enrollment is configured by this branch. The APK still works fully offline. Only a dedicated test project should run these rules; do not replace Firestore rules for unrelated apps.

**What already works on the phone build:** AI orb → `TVM Q11` (or `Simplex Q1`) → **Guide me step by step**. It waits for **Nimeelewa · Next step**, then offers **Check my answer** and a separate **Notes pembeni** reading. It uses the curated workbook, not a model or your private files. Settings → Campus events → a timed **Exam** or **Deadline** offers **2 hours** or **1 day before** and previews the EAT target. Editing or switching Off replaces/cancels the old request. Alerts remain inexact, local and opt-in; no subscription to cloud notifications.

## 1. Run the checks in Antigravity

Open this checkout on `arena/a8e90647-study`. If your worktree is clean, pull that branch before you start. Don't regenerate the Flutter runners over this repo.

```sh
npm ci
npm ci --prefix backend
npm test
npm run test:backend
npm run flutter:check
cd mobile
flutter pub get
flutter analyze
flutter test
```

`backend/test/` uses a fake identity store and providers; it makes no paid requests. `backend/bundle-content.mjs` copies only the public curated worksheet JSON for Functions. The tests are not a live Firebase/Cloudinary integration or a phone alarm test.

## 2. Configure a separate test project (do not paste secrets into chat)

1. In Firebase Console create a **dedicated StudyDesk test project**. Enable Firestore (choose a region near Functions; this code defaults to `europe-west1`) and one Auth provider: **Email/password** or **Google**. There is no in-app registration flow. Get the **UID** of your one test owner from Authentication → Users, not the email. The server verifies the ID token, checks revocation, checks that UID, and rejects anonymous accounts. Review billing (Functions deployment needs a billing-enabled project), set budget alerts and restrict the project's administrative access before deploying. Budget alerts are not a hard spend cap.
2. In Cloudinary use a dedicated product environment. Keep **authenticated**, **raw** delivery and no unsigned upload preset. Check the account's PDF delivery and raw-size settings. Test with a dummy PDF; do not switch to public delivery to get a download working.
3. In a local terminal with the Firebase CLI, create `backend/.env.<your-test-project-id>` from [`backend/.env.example`](../backend/.env.example). Set `STUDYDESK_OWNER_UID`, `STUDYDESK_CLOUD_NAME` and `STUDYDESK_CLOUD_KEY` there. Leave `STUDYDESK_TUTOR_ENABLED=false`. Do not put API secrets or service-account JSON in this file, the app, or Vite. Use Application Default Credentials in Functions, not an exported service-account key.
4. Start with Files only. In the terminal replace the project ID before running; enter the Cloudinary **API secret only at the Firebase CLI prompt**:

   ```sh
   firebase login
   PROJECT_ID='your-dedicated-studydesk-test-project-id'
   firebase functions:secrets:set STUDYDESK_CLOUD_SECRET --project "$PROJECT_ID"
   npm --prefix backend run bundle:content
   firebase deploy --only firestore:rules,functions:studydesk-owner:studyDeskFiles --project "$PROJECT_ID"
   ```

   Run from the repo root. The CLI prints the Functions URL; use it, don't guess it. If cloud permissions fail, check the runtime service account's Firestore access (`roles/datastore.user`), the ability to read Firebase Auth users for revocation checks (`firebaseauth.users.get`), and Secret Accessor on **only** the function's required secret. Do not relax the Firebase owner or Firestore rules to fix it. The HTTP function is reachable over HTTPS, but **every operation** requires an authorized owner token.
5. Only after preview/consent and local fallback are implemented and tested, set the separate Gemini key interactively with `firebase functions:secrets:set STUDYDESK_GEMINI_KEY --project "$PROJECT_ID"`. Verify a model available for your key (example `gemini-2.5-flash`), set `STUDYDESK_TUTOR_ENABLED=true` in the local project environment file, then `firebase deploy --only functions:studydesk-owner:studyDeskTutor --project "$PROJECT_ID"`. Disable it with the same flag set false and redeploy. No live Gemini requests are needed for the offline tutor.

Never share secrets, ID tokens, backup URLs or real documents in terminal transcripts, an Antigravity prompt, or an issue. Rotate accidental exposures. Prefer a separate signed Android test build for cloud wiring. Native and PWA clients stay offline unless explicitly configured; the Functions have **no browser CORS integration**.

## 3. Client contract — first wire one dummy PDF

Use the official FlutterFire SDK for optional owner sign-in, initialized separately from app startup. Keep the Firebase token with the SDK, use a fresh ID token as `Authorization: Bearer …` on each cloud request. Only include the correct Functions HTTPS URL in client configuration. Don't grant direct Firestore access: its rules deny all client reads and writes. The server uses the Admin SDK.

| Function | Request | Behavior |
|---|---|---|
| `studyDeskFiles` | `GET /v1/backups` | List the owner's receipts: `id`, name, byte count, SHA-256, state and created time. Not public links. |
| `studyDeskFiles` | `PUT /v1/backups/{id}` | After **Back up this PDF** confirmation, upload **raw bytes** with `Content-Type: application/pdf` and `X-StudyDesk-Filename` set to percent-encoded UTF-8. `id` is the existing lowercase 32-hex vault ID. `201` becomes **Backed up** only after provider type and downloaded bytes are verified; `200` on identical retry. |
| `studyDeskFiles` | `GET /v1/backups/{id}/file` | Verified PDF attachment returned to the owner by Functions (bounded at 8 MiB). Don't persist a temporary URL. Restore with a vault staging file and validate the expected SHA-256 before publishing a local copy. |
| `studyDeskFiles` | `DELETE /v1/backups/{id}` | Explicit **Remove cloud backup** confirmation. A `204` means the active asset was removed or absent, not deletion of the local file. Review provider retained-backup policy separately. |
| `studyDeskTutor` | `GET /v1/lesson/{pack}/{number}/{language}` | Preview provider/model plus exact curated context and its digest. `pack` = `tvm-questions` or `simplex-activities`; language = `sw` (Swanglish) or `en`. No model call. |
| `studyDeskTutor` | `POST` to the same lesson URL | Only after **Send this excerpt to Google Gemini** confirmation: JSON `{"digest":"…"}`. Treat changed previews (`409`) as requiring new consent. No notes, chats, filenames or PDF bodies in the request. Label generated plain text separately from the canonical answer and citations supplied by the server. |

The backup MVP is **PDF only, ≤8 MiB per upload**, 50 backups/200 MiB total. Word, PowerPoint, larger PDFs and class notes remain local. A failed/in-flight backup reserves quota until retried successfully or explicitly removed; allow up to two minutes after an interrupted write/deletion before retrying. Use separate badges for **On this phone**, **Backing up**, **Backed up** and **Retry**. No import, view, rebuild, boot or background service should start an upload. Closing the picker, cancellation, airplane mode and a cloud error must leave the local copy usable. Use the Android vault ID to stream privately, not exported paths, shell commands or base64 over Flutter channels. Do not add broad storage access. Server-side rate limits are per verified owner (e.g. 20 model calls per UTC day), not a defense against all cloud traffic or a replacement for billing controls.

## 4. Copy this task into Antigravity after setting up staging

> Work in the existing StudyDesk repo. Read `docs/antigravity-studydesk.md`, `backend/service.mjs` and `mobile/lib/documents/`. Implement **Android owner sign-in + a single explicit PDF backup** against `studyDeskFiles`. Keep the offline vault, setup-free debug build, EAT and current palette intact. Stream one user-selected staged document locally through the trusted `DocumentVault`, and authenticate with a transient Firebase ID token. Do not change Firestore rules or add client secrets. Show the exact file and Cloudinary destination before sending; list verified receipts and add separate restore/remove-cloud actions only after dummy-file round-trip tests pass. Do not turn on automatic uploads. Add failure, cancel, offline and sign-out tests. Stop at the working staging slice; do not merge or deploy production. Once that works, add the optional tutor button to the existing guided practice, preview the exact curated text before sending and always keep the offline calculator steps. Never forward the local notebook, schedule, original PDFs or reminder tokens to Gemini.

**Notification follow-up:** use local scheduling for confirmed dates, edits and tests. If adding Firebase Cloud Messaging later, use it for opt-in **verified changes or announcements**, not a second copy of the local class/exam alert. Test stable event IDs, collapse/replacement, TTL at event start, sign-out token cleanup and private lock-screen text. No AI guesses a date, cancels a class, changes an event or schedules a notification without the owner's confirmation.

## 5. Before using real material

- With no token, a revoked token and a different user's token, prove backup list/upload/download/delete and tutor explanation are denied. Direct Firestore requests should fail. Confirm the disabled tutor cannot call Gemini.
- On the test project, back up a non-sensitive PDF, retry the same ID and bytes, try an oversized or invalid file, restore and compare SHA-256. Confirm the unsigned Cloudinary URL is denied and no long-lived provider link is returned. Test removal and check the app's device copy still opens in airplane mode. Verify cleanup for failed writes; a provider response alone never means the file is backed up.
- Confirm that Cancel on tutor preview sends no POST. Test provider timeout, invalid text, rate limit and offline fallback. Use canonical formulas and answers as the authority; model phrasing can still be wrong.
- On Android, set a dummy exam with a long lead, edit the time/lead, then cancel. Check the EAT target when the phone zone isn't EAT, permission denial, reboot/force-stop behavior, and tap routing. After an app update reopen it for reconciliation. Compilation cannot prove alert timing on a handset.
