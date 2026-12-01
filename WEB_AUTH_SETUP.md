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

## Current setup
- Client ID: `24927221679-3qeujdhrass7sh5gf3fr0c44fvvoft6i.apps.googleusercontent.com`
- Scopes: email, spreadsheets, drive.readonly, drive.file (see
  `EXPORT_TROUBLESHOOTING.md`)

On web, tax data is kept in encrypted browser storage, which is weaker
protection than on a phone.
