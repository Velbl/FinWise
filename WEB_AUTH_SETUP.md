# Google Sign-In Web Authentication Setup

Web sign-in uses Google Identity Services (loaded in `web/index.html`) and needs
an OAuth client configured for the web.

## Setup

### 1. Verify OAuth Client Configuration
Go to [Google Cloud Console - Credentials](https://console.cloud.google.com/apis/credentials)

1. Find your OAuth 2.0 Client ID: `24927221679-3qeujdhrass7sh5gf3fr0c44fvvoft6i.apps.googleusercontent.com`
2. Click on it to edit
3. Under "Application type", ensure you have **both**:
   - Android client (for mobile)
   - Web client (for Chrome/web)

### 2. Configure Authorized JavaScript Origins (Web Only)
If you're running Flutter web locally or deploying to a domain, add these URIs:

**For Local Development:**
- `http://localhost`
- `http://localhost:8080`
- `http://localhost:3000`

**For Deployed Web App:**
- `https://yourdomain.com`
- Add any other domains where you host the app

### 3. Configure Authorized Redirect URIs
Add these redirect URIs:

**For Local Development:**
- `http://localhost/auth/callback`
- `http://localhost:8080/auth/callback`

**For Deployed Web App:**
- `https://yourdomain.com/auth/callback`

### 4. Rebuild and Test

After making changes in Google Cloud Console:

```bash
# Rebuild the web app
flutter clean
flutter build web

# Run locally to test. Keep the port fixed: the origin has to match an
# authorized JavaScript origin (http://localhost:8080).
flutter run -d chrome --web-port 8080
```

Web sign-in may also need the **People API** enabled in the same Google Cloud
project. `GoogleAuthService` omits `serverClientId` on web.

### 5. Alternative: Create Separate Web Client ID

If the current client ID is Android-only, create a new **Web application** OAuth client:

1. Go to [Credentials](https://console.cloud.google.com/apis/credentials)
2. Click "CREATE CREDENTIALS" → "OAuth client ID"
3. Select "Web application"
4. Add authorized JavaScript origins (see step 2)
5. Copy the new Client ID
6. Update the meta tag in `web/index.html` and `clientId` in
   `lib/services/google_auth_service.dart` with the new web client ID:
   ```html
   <meta name="google-signin-client_id" content="YOUR-NEW-WEB-CLIENT-ID.apps.googleusercontent.com">
   ```

## Troubleshooting

### Error: "Not a valid origin for the client"
- Go to Google Cloud Console → Credentials
- Edit your OAuth client
- Add your current URL to "Authorized JavaScript origins"

### Error: "popup_closed_by_user"
- This is normal if user closes the popup
- No configuration needed

### Error: "access_denied"
- Check if all required scopes are enabled in Google Cloud Console
- Verify the OAuth consent screen is configured

### Check Current Configuration
Run this in Chrome DevTools Console (F12) on your app:
```javascript
console.log(window.location.origin); // This URL must be in authorized origins
```

## Sharing with testers (GitHub Pages)

The web app is published to <https://velbl.github.io/FinWise/> by
`.github/workflows/pages.yml` on every push to master (or run it by hand from
the Actions tab). Anyone with a Google account can sign in, with no test-user
list, because the app requests only non-sensitive scopes (`email`,
`drive.file`). A first sign-in creates a `FinWise` folder with the `FinWise`
spreadsheet in the tester's Drive.

One-time setup:

1. **GitHub → Settings → Pages:** set Source to **GitHub Actions**. Free Pages
   needs a public repo.
2. **OAuth client (Web):** add the Authorized JavaScript origin
   `https://velbl.github.io` (origin only, no path).
3. **Google Auth Platform → Data access:** keep only `email`, `openid`,
   `profile` and `.../auth/drive.file`. Remove `spreadsheets` and
   `drive.readonly` because they would require verification.
4. **Branding:** set the home page to `https://velbl.github.io/FinWise/` and the
   privacy policy to `https://velbl.github.io/FinWise/privacy.html`. Don't
   upload a logo, because a logo needs brand verification.
5. **Audience:** set User type to External, then **Publish app** to move it to
   "In production". With only non-sensitive scopes there is no verification, no
   "unverified app" warning and no 100-user cap.

Tester flow: open the link, sign in with Google and allow access. The app
creates the sheet and the onboarding starts. On a phone, "Add to Home screen"
makes it feel like an app.

## Current setup
- Client ID: `24927221679-3qeujdhrass7sh5gf3fr0c44fvvoft6i.apps.googleusercontent.com`
- Scopes: email, drive.file (see `EXPORT_TROUBLESHOOTING.md`)

On web, tax data is kept in encrypted browser storage, which is weaker
protection than on a phone.
