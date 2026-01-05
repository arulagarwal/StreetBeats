# StreetBeats Setup Guide

This guide walks you through setting up the StreetBeats project with your own Firebase and Stripe credentials.

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Firebase Setup](#firebase-setup)
3. [Stripe Setup](#stripe-setup)
4. [iOS App Configuration](#ios-app-configuration)
5. [Local Server Configuration](#local-server-configuration)
6. [Running the Application](#running-the-application)
7. [Troubleshooting](#troubleshooting)

---

## Prerequisites

Before you begin, ensure you have the following installed:

- macOS 13+ (Ventura or later)
- Xcode 15+
- Node.js 18+ (for local Stripe server)
- A Google account (for Firebase)
- A Stripe account (for payments)

---

## Firebase Setup

### Step 1: Create a Firebase Project

1. Go to the [Firebase Console](https://console.firebase.google.com/)
2. Click "Create a project" or "Add project"
3. Enter a project name (e.g., "streetbeats-dev")
4. Optionally enable Google Analytics
5. Click "Create project"

### Step 2: Enable Authentication

1. In the Firebase Console, navigate to "Authentication" in the left sidebar
2. Click "Get started"
3. Go to the "Sign-in method" tab
4. Enable "Email/Password" provider
5. Click "Save"

### Step 3: Create Firestore Database

1. Navigate to "Firestore Database" in the left sidebar
2. Click "Create database"
3. Choose "Start in test mode" for development (or production mode with proper rules)
4. Select a Cloud Firestore location closest to your users
5. Click "Enable"


### Step 4: Configure Firestore Security Rules

1. In Firestore Database, go to the "Rules" tab
2. Replace the default rules with the contents of `firestore.rules` from this repository
3. Click "Publish"

### Step 5: Add iOS App to Firebase

1. In the Firebase Console, click the gear icon next to "Project Overview"
2. Select "Project settings"
3. Scroll down to "Your apps" and click the iOS icon
4. Enter the iOS bundle ID: `com.yourname.StreetBeats` (match your Xcode project)
5. Enter an app nickname (optional)
6. Click "Register app"
7. Download the `GoogleService-Info.plist` file
8. Place this file in `StreetBeats/App/Resources/` directory
9. Click "Next" through the remaining steps (SDK is already configured)

---

## Stripe Setup

### Step 1: Create a Stripe Account

1. Go to [Stripe Dashboard](https://dashboard.stripe.com/)
2. Sign up for a new account or log in
3. Complete the account setup process

### Step 2: Get API Keys

1. In the Stripe Dashboard, click "Developers" in the left sidebar
2. Click "API keys"
3. You will see two keys in test mode:
   - **Publishable key** (starts with `pk_test_`)
   - **Secret key** (starts with `sk_test_`)
4. Copy both keys - you will need them for configuration

Note: For development, always use test mode keys. Never use live keys in development.

---

## iOS App Configuration

### Step 1: Create Config.swift


1. Navigate to `StreetBeats/App/Configuration/`
2. Copy `Config.swift.example` to `Config.swift`:
   ```bash
   cp StreetBeats/App/Configuration/Config.swift.example StreetBeats/App/Configuration/Config.swift
   ```
3. Open `Config.swift` in a text editor
4. Replace the placeholder values:

```swift
// Replace this line:
private static let STRIPE_KEY = "pk_test_YOUR_STRIPE_PUBLISHABLE_KEY_HERE"

// With your actual Stripe publishable key:
private static let STRIPE_KEY = "pk_test_51abc..." // Your actual key
```

5. Update the Firebase project IDs:
```swift
static var firebaseProjectId: String {
    switch AppEnvironment.current {
    case .staging:
        return "your-actual-firebase-project-id"
    case .production:
        return "your-actual-firebase-project-id"
    }
}
```

### Step 2: Add GoogleService-Info.plist

1. Ensure the `GoogleService-Info.plist` file from Firebase is placed in:
   ```
   StreetBeats/App/Resources/GoogleService-Info.plist
   ```
2. In Xcode, verify the file is included in the target's "Copy Bundle Resources" build phase

---

## Local Server Configuration

The local server handles Stripe PaymentIntent creation for testing.


### Step 1: Create server.js

1. Navigate to the `LocalServer/` directory
2. Copy `server.example.js` to `server.js`:
   ```bash
   cp LocalServer/server.example.js LocalServer/server.js
   ```
3. Open `server.js` in a text editor
4. Replace the placeholder keys with your actual Stripe keys:

```javascript
// Replace these lines:
const STRIPE_SECRET_KEY = 'sk_test_YOUR_STRIPE_SECRET_KEY_HERE';
const STRIPE_PUBLISHABLE_KEY = 'pk_test_YOUR_STRIPE_PUBLISHABLE_KEY_HERE';

// With your actual keys:
const STRIPE_SECRET_KEY = 'sk_test_51abc...'; // Your secret key
const STRIPE_PUBLISHABLE_KEY = 'pk_test_51abc...'; // Your publishable key
```

### Step 2: Install Dependencies

```bash
cd LocalServer
npm install
```

### Step 3: Start the Server

```bash
npm start
```

The server will run on `http://localhost:3000`.

---

## Running the Application

### Step 1: Start the Local Server


```bash
cd LocalServer
npm start
```

Verify the server is running by visiting `http://localhost:3000/health`

### Step 2: Open Xcode Project

```bash
open StreetBeats.xcodeproj
```

### Step 3: Build and Run

1. Select your target device or simulator (iOS 17+)
2. Press `Cmd + R` to build and run

### Testing Payments

Use these Stripe test card numbers:

| Card Number | Result |
|-------------|--------|
| `4242 4242 4242 4242` | Success |
| `4000 0000 0000 9995` | Declined |
| `4000 0025 0000 3155` | 3D Secure Required |

Use any future expiration date (e.g., 12/34) and any 3-digit CVC (e.g., 123).

---

## Troubleshooting

### Firebase Issues

**"GoogleService-Info.plist not found"**
- Ensure the file is in `StreetBeats/App/Resources/`
- Verify the file is added to the Xcode project target

**Authentication errors**
- Verify Email/Password authentication is enabled in Firebase Console
- Check that the bundle ID in Firebase matches your Xcode project


### Stripe Issues

**"Stripe publishable key not configured"**
- Verify `Config.swift` exists and contains your actual Stripe key
- Ensure the key does not contain "YOUR_" placeholder text

**Payment fails with network error**
- Ensure the local server is running (`npm start` in LocalServer/)
- Check that the server is accessible at `http://localhost:3000`
- Verify both Stripe keys (secret and publishable) are correctly configured

**"Invalid API Key provided"**
- Double-check you are using test mode keys (starting with `pk_test_` and `sk_test_`)
- Ensure there are no extra spaces or characters in your keys

### Build Issues

**Module not found errors**
- Clean the build folder: `Cmd + Shift + K`
- Delete derived data: `rm -rf ~/Library/Developer/Xcode/DerivedData`
- Rebuild the project

**iOS version mismatch**
- Ensure your deployment target is iOS 17+
- Update your simulator or device if necessary

### Location Issues

**Location not updating**
- Check location permissions in Settings > Privacy > Location Services
- For Simulator: Debug > Location > Custom Location

---

## Security Notes

- Never commit files containing API keys to version control
- The `.gitignore` file is configured to exclude sensitive files
- Always use Stripe test keys during development
- Rotate your API keys if they are accidentally exposed
- Review Firebase security rules before deploying to production
