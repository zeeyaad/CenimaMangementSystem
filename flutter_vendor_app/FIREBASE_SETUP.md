# Firebase Setup Guide

## Step 1: Create Firebase Project

1. Go to https://console.firebase.google.com/
2. Click "Create a project" or "Add project"
3. Project name: `cinema-management-app`
4. Accept default settings and create

## Step 2: Register Android App

1. In Firebase Console, click the Android icon
2. Package name: `com.example.flutter_vendor_app`
3. SHA-1 fingerprint (optional): Leave blank or add if you have one
4. Click "Register app"
5. Click "Download google-services.json"
6. Save the file to: `android/app/google-services.json`

## Step 3: Update Android Build Files

### android/build.gradle
Add to the `dependencies` section inside `buildscript`:
```gradle
classpath 'com.google.gms:google-services:4.3.15'
```

### android/app/build.gradle
Add at the END of the file (after all dependencies):
```gradle
apply plugin: 'com.google.gms.google-services'
```

## Step 4: Enable Firebase Services

In Firebase Console:

### Authentication
1. Go to Authentication → Sign-in method
2. Enable "Email/Password"

### Cloud Firestore
1. Go to Firestore Database
2. Create database in "Test mode" (for development)
3. Region: `us-central1` (or your preferred region)

### Firebase Storage
1. Go to Storage
2. Create bucket with default settings

### Cloud Messaging
1. Go to Cloud Messaging
2. Note the Project ID and Sender ID

## Step 5: Run the App

```bash
flutter clean
flutter pub get
flutter run
```

## Troubleshooting

**Error: "Failed to load FirebaseOptions from resource"**
- Make sure `google-services.json` is in `android/app/`
- Try: `flutter clean` then `flutter run`

**Error: "No Firebase App '[DEFAULT]' has been created"**
- Firebase initialization failed
- Check google-services.json location and content

**Build fails with "Gradle sync failed"**
- Run: `flutter clean`
- Then: `flutter pub get`
- Then: `flutter run`

## Expected Result

Once configured, the app will:
✅ Authenticate users with Firebase Auth
✅ Fetch movies from Firestore
✅ Save bookings to Firestore
✅ Upload movie posters to Firebase Storage
✅ Show real analytics data from Firestore

The demo data will only load if Firebase isn't properly configured.
