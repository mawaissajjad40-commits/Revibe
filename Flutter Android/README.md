# ReVibe Smart Waste

ReVibe is a Flutter and Dart Android app for reporting waste, assigning a pickup, and recording what reaches the recycling plant. The supplied release connects to the live Firebase project `revibe-smart-waste`.

## Install and use

1. Install the signed classroom APK on an Android device with an internet connection.
2. Open **Sign in or create account**. The public form offers **Citizen** and **Commercial**.
3. A citizen can submit a free waste report with a photo, notes, and a map pin. A commercial customer can request a paid pickup and add a payment reference.
4. Sign in as an administrator with the privately delivered ReVibe app credentials. Open **Staff accounts** from the top bar or profile. Set a name, email, initial password, and either **Driver** or **Plant manager** as the role.
5. Open **Review queue**, verify a paid pickup when required, and assign a driver. The driver signs in with their new credentials and marks the job collected. The plant manager signs in and saves a material record.
6. The original customer sees the latest status in **Reports**. Open the ticket to see its progress timeline.

The payment reference is for manual verification. The app has no payment gateway. The demo commercial fee is PKR 1,500. Maps use OpenStreetMap data and need internet to load map tiles.

## Rebuild the live APK

From the extracted project directory:

```text
flutter pub get
flutter test
flutter build apk --release --dart-define-from-file=firebase.cloud.json
```

`firebase.cloud.json` contains Firebase's public Android client configuration for package `dev.revibe.revibe`. It contains no account passwords or service-account keys. The release uses Android's debug signing key for classroom installation. A Play Store release requires your own release signing configuration.

## Live Firebase setup on this laptop

1. Create the Spark project and register Android package `dev.revibe.revibe`. Download the Android configuration and put its project ID, API key, Android app ID, and sender ID in `firebase.cloud.json`.
2. In Authentication, enable **Email/Password**. Create the first administrator as an Authentication user with a unique password.
3. Create the default Standard Cloud Firestore database in `asia-south1`. Deploy the included rules using the project owner's Firebase CLI account:

```text
firebase --project revibe-smart-waste deploy --only firestore:rules
```

4. In Cloud Firestore, add a document in `members` using the administrator's Authentication UID as the document ID. Add `name`, `email`, and `role` with the value `admin`. Use the exact email from Authentication.
5. Sign in on Android. Use the staff directory to create drivers and plant managers. Their credentials are created in Firebase Authentication. Firestore saves the matching profile, creator ID, and creation time.

The administrator stays signed in during staff setup. A separate Firebase Auth session creates the staff login. If the profile write is interrupted after Authentication creates the login, submit the same form with the same credentials to finish the setup. Firestore blocks public sign-up from writing a staff or admin role, and checks the authenticated UID and email before allowing role actions.

## Local development

Building without the cloud definitions opens the on-device demo and a local Firebase sign-in option. The local demo keeps its data on the device. To exercise Firebase in local development, install the Firebase CLI and Java 21 or newer, then run:

```text
firebase emulators:start --project demo-revibe --only auth,firestore
python tools/local_firebase.py
python tools/local_firebase.py --test
flutter run
```

The first line runs in its own terminal. The Android Emulator reaches the local services via `10.0.2.2`. The local accounts are `citizen@revibe.demo`, `commercial@revibe.demo`, `admin@revibe.demo`, `collector@revibe.demo` and `plant@revibe.demo`. Their emulator-only password is `ReVibeDemo!24`.

## Source files

- `lib/main.dart` has sign-in, sign-up, and shared screen elements.
- `lib/pages.dart` and `lib/report_pages.dart` have role dashboards, photo and GPS reporting, tracking, assignment, and material records.
- `lib/staff.dart` has the administrator's staff setup screen and directory.
- `lib/store.dart` connects Firebase Authentication and Cloud Firestore and keeps local demo data.
- `firestore.rules` enforces role access and valid report updates.
- `test/workflow_test.dart` and `tools/local_firebase.py` check the main workflow and Firestore permissions.

Map data is from [OpenStreetMap contributors](https://www.openstreetmap.org/copyright). The cover and demo photo are generated artwork.
