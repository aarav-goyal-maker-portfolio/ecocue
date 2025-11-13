# Google Play Store Deployment Guide

## Prerequisites Completed ✅
- ✅ Package name changed from `com.example.ecohealth` to `com.ecocue.app`
- ✅ ProGuard/R8 enabled (minifyEnabled = true, shrinkResources = true)
- ✅ App description updated in pubspec.yaml
- ✅ Debug code and large commented sections removed

## Step 1: Generate Upload Keystore

Before building for release, you need to create a keystore for signing your app.

Run this command in your terminal:

```bash
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

**Important:** 
- You'll be asked to create a password - **REMEMBER THIS PASSWORD**
- You'll be asked for your name, organization, etc.
- Keep the keystore file (`upload-keystore.jks`) in a **SAFE LOCATION**
- **NEVER** commit this file to version control

## Step 2: Create key.properties File

Create a file named `key.properties` in the `android/` directory with this content:

```properties
storeFile=/Users/YOUR_USERNAME/upload-keystore.jks
storePassword=YOUR_STORE_PASSWORD
keyAlias=upload
keyPassword=YOUR_KEY_PASSWORD
```

Replace:
- `YOUR_USERNAME` with your actual macOS username
- `YOUR_STORE_PASSWORD` with the password you created in Step 1
- `YOUR_KEY_PASSWORD` with the key password (usually same as store password)

**Example:**
```properties
storeFile=/Users/anantsinghal/upload-keystore.jks
storePassword=MySecurePass123!
keyAlias=upload
keyPassword=MySecurePass123!
```

## Step 3: Build Release APK

Once you have the keystore and key.properties set up, run:

```bash
flutter build apk --release
```

The APK will be generated at:
```
build/app/outputs/flutter-apk/app-release.apk
```

## Step 4: Build Release App Bundle (Recommended)

For smaller download sizes and better optimization, build an AAB (Android App Bundle):

```bash
flutter build appbundle --release
```

The AAB will be generated at:
```
build/app/outputs/bundle/release/app-release.aab
```

**Note:** Google Play Console prefers AAB over APK for new apps.

## Step 5: Upload to Google Play Console

1. Go to [Google Play Console](https://play.google.com/console)
2. Create a new app or select your existing app
3. Navigate to "Release" → "Production" (or "Internal testing" for testing first)
4. Click "Create new release"
5. Upload the `app-release.aab` file
6. Fill in release notes
7. Review and roll out

## Important Notes

### App Information for Play Store Listing:
- **App Name:** EcoCue
- **Package Name:** com.ecocue.app
- **Version:** 1.0.0 (Build 1)

### Required Assets (prepare these before upload):
- High-res icon (512x512 PNG)
- Feature graphic (1024x500 PNG)
- Screenshots (at least 2, max 8)
- App description (short and full)
- Privacy policy URL

### Content Rating:
Make sure to complete the content rating questionnaire in Play Console.

### Privacy Policy:
You'll need a privacy policy URL for apps that collect user data.

## Testing Before Release

Consider using Internal Testing or Closed Testing tracks first:

```bash
# For testing build
flutter build appbundle --release

# For debug testing on device
flutter run --release
```

## Troubleshooting

### If build fails with signing errors:
- Double-check `key.properties` file paths and passwords
- Ensure keystore file exists at the specified path
- Verify the keyAlias matches what you created

### If you get ProGuard errors:
The app is configured with ProGuard rules. If you encounter issues, check:
- `android/app/proguard-rules.pro`

### To build without signing (debug only):
```bash
flutter build apk --debug
```

## Security Reminders 🔒

- **NEVER** commit `key.properties` to git (already in .gitignore)
- **BACKUP** your keystore file in a secure location
- **STORE** passwords securely (consider using a password manager)
- If you lose your keystore, you **CANNOT** update your app on Play Store

## Next Steps After Upload

1. Complete store listing with all metadata
2. Add screenshots and graphics
3. Set pricing and distribution
4. Complete content rating
5. Review and publish

Good luck with your Play Store launch! 🚀
