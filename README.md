# Couple MT (Private 2-Person Relationship App)

A private 2-person Flutter Android app featuring role-based access (`admin` vs `partner`), offline-first Firestore sync, D-Day & Mood dashboard, 1-on-1 private chat, shared notes & checklists, live OpenStreetMap location sharing, Shared Cloud Media Vault + device gallery viewer, biometric-locked Admin Control Center, and zero hardcoded secrets for safe hosting in a public GitHub repository.

---

## 1-Click Cloud APK Build (No Local Flutter Required)

This repository includes [`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml), which builds `Couple-MT.apk` for free on GitHub Actions and publishes a direct download link at:

- **`https://github.com/myothuonion-ui/Couple-MT/releases/latest`**

### Step 1: Add GitHub Repository Secrets
Go to **GitHub Repo -> Settings -> Secrets and variables -> Actions -> New repository secret** and add:

1. **`GOOGLE_SERVICES_JSON_BASE64`** *(Required for Firebase)*
   Generate on Windows PowerShell from your downloaded `google-services.json`:
   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("google-services.json")) | Set-Clipboard
   ```
   Paste the clipboard string into `GOOGLE_SERVICES_JSON_BASE64`.
2. **Optional Secrets (OneSignal & Shared Cloud Album):**
   - `ONESIGNAL_APP_ID`, `ONESIGNAL_REST_API_KEY`
   - `CLOUD_STORAGE_PROVIDER` (`cloudinary` or `supabase`)
   - `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_UPLOAD_PRESET`
   - `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_MEDIA_BUCKET`

### Step 2: Configure Firebase Console
1. Register Android package `com.couplemt.app` in Firebase Project (Spark Free Tier) and add your SHA-1 fingerprint for Google Sign-In.
2. Deploy [`firebase/firestore.rules`](firebase/firestore.rules) in Firestore Database -> Rules.
3. Manually add your 2 authorized documents in `users/{uid}`:
   ```json
   {
     "role": "admin",
     "displayName": "Your Name",
     "partnerUid": "<PARTNER_UID>"
   }
   ```
   and
   ```json
   {
     "role": "partner",
     "displayName": "Partner Name",
     "partnerUid": "<ADMIN_UID>"
   }
   ```
4. Create `app_settings/media_access`:
   ```json
   {
     "allow_photos": false,
     "allow_videos": false,
     "allow_location_sharing": false,
     "allow_notifications": true
   }
   ```

### Step 3: Push to `main` & Download APK
Push this code to `main` (or trigger **Actions -> Build Couple MT APK -> Run workflow**). Once green, download **`Couple-MT.apk`** directly from:
**`https://github.com/myothuonion-ui/Couple-MT/releases/latest`**
