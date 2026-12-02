# StudyDesk · Cloud Accounts & Architecture Reference

> **Security rule:** This file stores **non-secret** identifiers and Gmail account ownership notes only so you never lose track across multiple Gmails. API secrets belong strictly in gitignored `.env.local` and EC2 `/opt/n8n/ai.env` — never commit secrets to Git.

## Account Ownership Map

| Service | Owner Gmail | Identifier / Endpoint | Notes |
| --- | --- | --- | --- |
| **Cloudinary (Files & Media)** | `noellyne.ai@gmail.com` | Cloud name: `gtxi7d4f` · Preset: `Studyapp` (Unsigned) | `overwrite: false`, `use_filename: true`, `unique_filename: false`, ML image/video/raw. Files upload to `studydesk/{uid}/{course}/...` |
| **Firebase (Auth, Firestore, Hosting)** | `davidbyanmwijage@gmail.com` | Project ID: `studydesk-uaut` (Project #`791108995083`) | Spark Free plan (no billing required). Firestore `(default)` in `europe-west1`. Auth: Email/Password + Google Sign-In. |
| **Firebase Web App** | `davidbyanmwijage@gmail.com` | App ID: `1:791108995083:web:a8bfc50ffaa9070ee51f0e` | Hosting URL: `https://studydesk-uaut.web.app` |
| **Firebase Android App (APK)** | `davidbyanmwijage@gmail.com` | App ID: `1:791108995083:android:71d74700a25e03a0e51f0e` | Package: `tz.altraware.studydesk` (`mobile/android/app/google-services.json`) |
| **EC2 n8n AI & Ops Hub** | `faidahq.tz@gmail.com` (AWS `443682448928`) | `https://mwijay.duckdns.org/webhook/studydesk-hub` | Workflow ID: `KjKYN9t4DmsBP933` (`StudyDesk — AI Study Hub & Cloudinary Ops v1.0`). Uses Groq + Gemini 2.5 Flash from `/opt/n8n/ai.env`. |

## Optional EC2 One-Liner for Remote Cloudinary Delete

Client uploads use the unsigned `Studyapp` preset directly. Deleting a file removes the Firestore receipt immediately; to also delete the remote asset in Cloudinary automatically via n8n, add your Cloudinary secret to `/opt/n8n/ai.env` on EC2 (`i-0cc1e65a07b17d1d5`) and recreate the n8n container:

```bash
# Run on EC2 via AWS Systems Manager Session Manager
cat <<'EOF' >> /opt/n8n/ai.env
STUDYDESK_CLOUDINARY_CLOUD_NAME=gtxi7d4f
STUDYDESK_CLOUDINARY_API_KEY=951535135965544
STUDYDESK_CLOUDINARY_API_SECRET=<your-cloudinary-api-secret>
EOF
cd /opt/n8n && docker compose up -d
```

> If your Cloudinary API secret was ever shared in a chat or terminal log, rotate it in **Cloudinary Console → Settings → Access Keys** and update `.env.local` + `/opt/n8n/ai.env`.
