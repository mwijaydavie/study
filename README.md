# StudyDesk · UAUT BIT Year 2

A personal, phone-friendly study desk for Mwijay Davie. It uses **Semester 1, academic year 2026/27** and **East Africa Time (Africa/Dar_es_Salaam, UTC+3)** regardless of the phone's time zone.

- **Home:** a short “Karibu, Mwijay” welcome, the current or next campus activity in EAT, and direct links to the timetable and materials.
- **Timetable:** day/week views, the current or next scheduled activity, class rooms, lecturers and a print-friendly PDF. This is transcribed from **page 2** of the UAUT *CoEIT/BIT Weekly Class Timetable — Updated Revised Draft*. It contains 11 classes and Wednesday Chapel; empty slots were not treated as classes. Confirm changes with UAUT.
- **Study plan:** six suggested study blocks around class time, with a concrete output for each. The checklist starts over each Monday in EAT and stores progress only in the current browser, not in a cloud account.
- **Materials:** searchable course folders, short explanations, an editable Word planner, and an eight-slide editable OOAD PowerPoint. The networking PDFs are grouped by topic with **course code unconfirmed**. See the [materials index](study-materials/README.md).

## Run and install

```sh
npm ci               # Node.js 22.12+ (or a newer supported release)
npm run dev          # live development; no service worker
npm test             # timetable, EAT rollover, study blocks and offline-worker checks
npm run build        # static output + versioned offline cache in dist/
npm run preview      # serve the production build locally
```

Serve `dist/` from the **root** of a stable HTTPS URL for everyday phone use. Use the `build` command (not Vite's standalone build command) so the service worker is generated. The same static site works without an API, accounts or environment variables. If deploying to a shared host, review the name and the timetable; it is not an authenticated app. The Arena preview link can expire.

Open the HTTPS site **directly in the phone browser**, not inside an embedded preview. On **Android/Chrome**, use the app’s **Install app** button or Chrome’s menu → **Install app / Add to Home screen**. On **iPhone/Safari**, use **Share → Add to Home Screen**. Open from the icon **while online** and wait for **Offline ready** (also shown in the install dialog). Then try airplane mode. The saved timetable, guides, study kit and on-device checklist work without a connection. New changes need an online check; if the browser clears the app’s storage, set it up online again. For local HTTP, use the production preview on localhost to test the service worker.

The installed app opens from its cached release first, even on a poor connection. When another release has downloaded, choose **Update now** to switch to it. Existing study checklist entries stay on the device. Serve `/sw.js` with `Cache-Control: no-cache` on any permanent host so clients can check for new releases.

## Web appearance and motion

The web edition opens on Home. The welcome plays once per tab and does not delay study links or show on direct links to the timetable, plan, and guides. Light is the default. The **Appearance** button lets you keep Light, choose Dark or System, or replay the welcome. Reduced motion disables the welcome and live effects; without WebGL2, Home uses the bundled static art. Both work offline once the app reports **Offline ready**.

The blue workspace spans Home, navigation, timetable, study plan, forms and materials in both Light and Dark. The ice-blue welcome and Home use **GradientASCII** (JavaScript + CSS), and the Home revision card uses **Grainient**. Both are from [React Bits by David Haz](https://github.com/DavidHDev/react-bits/tree/8252a56864a29d98e990b88e7c45bb0ddb81a124) and integrated in `src/components/effects/` with capped frame rates and static fallbacks. See the [React Bits license](public/licenses/react-bits.txt) and font notices in `public/licenses/`. The still backdrops in `public/art/desk-*.webp` can be regenerated with `python scripts/generate-desk-backdrops.py` (Pillow and DejaVu Sans Mono). The Flutter app uses the bundled still artwork and its own appearance settings.

## Update the semester or study kit

- `src/data/semester.json` is the source for official times, names and venues. Update it only from the applicable BIT Year 2 revision and update the source fields and tests together.
- `src/data/plan.json` and `src/data/guides.json` contain suggested self-study and guides, separate from the official class hours.
- **Materials → FN200** has 35 TVM calculations; **ST119** has six Simplex activities with every tableau and a separate solution reveal. The curated data is produced by `python3 scripts/generate-worked-practice.py`, then synced to Flutter. Both originals stay in ignored `source/` folders.
- `public/downloads/` contains the three original, generated study aids. After timetable or study-plan changes, regenerate and rebuild:

  ```sh
  python -m pip install PyMuPDF python-docx python-pptx
  python scripts/generate-study-kit.py
  npm run build
  ```

- To recreate the locally organized original PDFs and private ZIP, run `python scripts/import-materials.py '/path/to/uploads'`. This copies the five required PDFs and any available FN200 handouts and the two practice worksheets into their module subfolders. Original handouts and the private ZIP are not tracked or bundled in the website.

## Mwijay’s personal Flutter app

The [personal Flutter app](mobile/README.md) in `mobile/` bundles the timetable, study plan and materials independently of the web preview. Run `npm run flutter:sync` when updating shared content, then rebuild the native app. On Android, **Settings → Class reminders** saves an inexact notification for a confirmed class date. **Settings → Campus events** adds manually entered offline events, optional StudyDesk notifications, and an optional Calendar editor or `.ics` handoff without reading your calendars. **Materials → My files** imports your own PDF, Word and PowerPoint copies offline; [The Cloudinary PDF backup server exists but is not connected to the app](docs/cloudinary-documents.md).

**Home** shows today’s campus activity, quick capture and pinned notes. The floating dock retains **Home**, **Plan**, **Materials**, and **Settings**, with a separate **AI** orb. **Settings → Appearance** offers System, Light and Dark; the startup screen and workspace use blue tones. **Plan** still reads the same revised BIT Year 2 timetable in EAT.

Tap **AI** to look up classes or find explanations in the bundled guides. Try `ratiba ya leo`, `software myths`, `PV formula`, `hub vs switch` or `simplex pivot`. **Materials** has the new Time Value of Money and OOAD myths/crisis guides, expanded networking notes, and lecturer-format Simplex. **Study Coach** has 45 explained questions across FN200, IS274, Networking and Simplex, with five-question rounds and local EAT history. [No online AI or PDF scanning is enabled](docs/study-coach-ai.md). **Materials → Source library** groups guides, workbooks, and citations by original handout. On Android, import your downloaded PDF there or through **My files** to open a private copy. **Home → Class notes** is a separate offline notebook with course selection, search, and explicit Save; notes are not sent to the assistant.

The prior [automated Android build and APK checks](https://github.com/mwijaydavie/study/actions/runs/44665581944) passed for `0.7.0+7`. This verification did not publish an APK. The [offline check on Mwijay’s Android 17 phone](mobile/README.md#phase-1-phone-check) is not yet run. The [step-by-step prompts](docs/mwijay-flutter-next-prompts.md) leave stronger alarms, offline budgeting and online AI separate. The PWA remains the web edition.

## Private backend and Antigravity handoff

See the [Firebase + Cloudinary + tutor setup](docs/antigravity-studydesk.md) for staging, the API contract and a copyable Antigravity task. `npm ci --prefix backend` then `npm run test:backend` checks the owner-only Functions with local fixtures. Firebase Auth and Firestore guard private PDF receipts; Cloudinary stores authenticated raw files. Nothing is deployed or linked to the installed app. The native guided worksheet tutor and longer local Campus event reminders do **not** need cloud credentials.

## Future UAUT Connect pilot

Start with the [timetable pilot roadmap](docs/uaut-connect-roadmap.md) once the personal app works offline on Mwijay’s phone. It covers the programme/year picker, proposed subdomain, optional Google sign-in, and approval and publishing workflow. No Firebase project, public deployment, admissions site or DNS settings were changed here.

## UAUT student submission covers

For coursework, reports, and formal presentations, use a clean cover with the supplied UAUT logo, the student's formal name and student ID, and the assignment details. Follow any lecturer-provided template or cover instructions first. Keep the logo and student ID off the public app and out of tracked Git files.

Reusable Word and PowerPoint covers live in `study-materials/private/covers/`. Fill in the title, course, lecturer or supervisor, and submission date before turning in the document. To regenerate them, keep the supplied `logo.png` and a `profile.json` containing `student_name` and `student_id` strings inside `study-materials/private/`, then run `python scripts/generate-uaut-covers.py` with `python-docx` and `python-pptx` installed. This private directory is intentionally ignored by Git and isn't part of the PWA or the materials ZIP.
