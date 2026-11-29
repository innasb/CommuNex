# CommuNex

A cross-platform real-time messaging application built with **Flutter**, **Firebase**, **Riverpod**, and **Gemini AI**.

---

## Features

- **Authentication**: Email/password sign-in, registration, and password reset powered by Firebase Auth, with automatic route guards via `go_router`.
- **Real-Time Messaging**: Instant 1-on-1 text and image messaging backed by Cloud Firestore and Firebase Storage (`image_picker`, `cached_network_image`, `photo_view`).
- **Rich Chat Experience**:
  - Typing indicators and online/offline user presence tracking
  - Read receipts and per-conversation unread message counts
  - Emoji reactions on messages
- **AI Smart Replies**: Context-aware quick reply suggestions (up to 3 short replies) generated with Google's `gemini-1.5-flash` model via `google_generative_ai`.
- **Push Notifications**: Foreground and background notifications using Firebase Cloud Messaging (`firebase_messaging`), `flutter_local_notifications`, and a Cloud Functions Firestore trigger (`onMessageCreated`).
- **User Profiles & Theming**: Customizable profile photo and display details, plus Light and Dark theme switching.
- **Voice & Video Calls *(Coming Soon)***: Dedicated Calls tab prepared for upcoming real-time calling support.

---

## Tech Stack

| Layer | Technology |
| --- | --- |
| **Framework** | Flutter (Dart SDK `>=3.4.1 <4.0.0`) |
| **State Management** | `flutter_riverpod` |
| **Navigation** | `go_router` |
| **Backend & Storage** | Firebase (`firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`) |
| **Notifications** | `firebase_messaging`, `flutter_local_notifications`, Cloud Functions (`functions/index.js`) |
| **AI** | `google_generative_ai` (`gemini-1.5-flash`) |
| **Configuration** | `flutter_dotenv` |

---

## Project Structure

```text
lib/
├── main.dart                     # App entry point, dotenv & Firebase initialization
├── app.dart                      # GoRouter configuration & MaterialApp theme setup
├── firebase_options.dart         # Generated Firebase platform options
├── core/
│   ├── models/                   # Conversation, Message, and User models
│   ├── providers/                # Riverpod providers (auth, chat, user, theme)
│   ├── services/                 # Auth, Chat, User, Notification, and SmartReply services
│   ├── theme/                    # Light & Dark Material themes
│   └── widgets/                  # Shared UI components (e.g., UserAvatar)
└── features/
    ├── auth/                     # Login, Register, Forgot Password screens
    ├── calls/                    # Calls tab (coming soon placeholder)
    ├── chat/                     # Chat list, chat room, create chat, and message widgets
    ├── home/                     # Bottom navigation shell, presence & notification init
    └── profile/                  # Profile editing, avatar upload, theme toggle, sign out
functions/
├── index.js                      # Cloud Function: FCM push notification on new message
└── package.json
```

---

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `>=3.4.1 <4.0.0`)
- A Firebase project with **Authentication** (Email/Password), **Cloud Firestore**, **Firebase Storage**, and **Cloud Messaging** enabled
- *(Optional)* A [Google Gemini API key](https://aistudio.google.com/) for AI Smart Replies
- *(Optional)* [Firebase CLI](https://firebase.google.com/docs/cli) and Node.js if deploying Cloud Functions

### 1. Clone and install dependencies

```bash
git clone <repository-url>
cd CommuNex
flutter pub get
```

### 2. Configure environment variables

Copy `.env.example` to `.env` in the project root and fill in your keys:

```bash
cp .env.example .env
```

```env
AGORA_APP_ID=your_agora_app_id_here
GEMINI_API_KEY=your_gemini_api_key_here
```

> **Note:** `.env` is declared as a Flutter asset in `pubspec.yaml` and must exist before building or running the app. If `GEMINI_API_KEY` is omitted or left as the placeholder, smart-reply suggestions are automatically disabled.

### 3. Configure Firebase

If you are connecting your own Firebase project, run the FlutterFire CLI to regenerate `lib/firebase_options.dart` and platform config files (such as `android/app/google-services.json`):

```bash
flutterfire configure
```

### 4. Deploy Cloud Functions *(Optional)*

To enable server-side FCM push notifications when new messages are created:

```bash
cd functions
npm install
cd ..
firebase deploy --only functions
```

### 5. Run the app

```bash
flutter run
```

---

## Running Tests

```bash
flutter test
```
