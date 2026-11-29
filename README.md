# CommuNex 💬

[![CI](https://github.com/your-username/CommuNex/actions/workflows/ci.yml/badge.svg)](https://github.com/your-username/CommuNex/actions/workflows/ci.yml)

A modern real-time messaging application built with **Flutter**, **Riverpod**, **GoRouter**, and **Firebase**, featuring a custom **Liquid Glass** design system and **Gemini AI** smart replies.

---

## ✨ Features

- **Liquid Glass UI & Animations** — Custom `GlassContainer` with `BackdropFilter` blur, specular rim lighting, drifting ambient `LiquidBackground`, sliding glass dock, Hero avatar transitions, and spring-physics press feedback.
- **Real-Time Messaging** — Instant 1-on-1 chat with text & image attachments (Firebase Storage + full-screen `PhotoView`).
- **Read Receipts & Unread Badges** — Live `✓✓` delivery/read status and per-conversation unread counters.
- **Typing Indicators & Online Presence** — Real-time `"is typing"` animation, online green dots, and `"last seen"` timestamps.
- **Emoji Reactions** — Long-press any message to react with emojis via Firestore transactions.
- **AI Smart Replies (Gemini)** — Context-aware quick reply suggestions powered by `google_generative_ai`.
- **Push Notifications (FCM)** — Foreground & background notifications with deep-linking directly into the conversation.
- **Persisted Dark / Light Mode** — Material 3 themes persisted locally with `shared_preferences`.

---

## 🏗️ Architecture

```
lib/
├── main.dart                    # App bootstrap, dotenv, Firebase & FCM background handler
├── app.dart                     # GoRouter with auth-guarded routes
├── core/
│   ├── models/                  # UserModel, ConversationModel, MessageModel
│   ├── providers/               # Riverpod providers (auth, user, chat, persisted theme)
│   ├── services/                # AuthService, UserService, ChatService, NotificationService, SmartReplyService
│   ├── theme/                   # Liquid Glass light & dark ThemeData
│   └── widgets/                 # GlassContainer, LiquidBackground, GlassPressScale, UserAvatar, EmptyState, ChatListSkeleton
└── features/
    ├── auth/                    # Login, Register, Forgot Password
    ├── home/                    # Animated floating Liquid Glass dock
    ├── chat/                    # ChatList, ChatScreen, CreateChat + MessageBubble, MessageInput, TypingIndicator
    ├── calls/                   # Calls placeholder
    └── profile/                 # Editable profile, avatar upload, theme & AI toggles
```

```mermaid
flowchart LR
    UI["Flutter UI\n(Liquid Glass)"] --> RP["Riverpod\nProviders"]
    RP --> SVC["Services\n(Auth / Chat / User / AI)"]
    SVC --> FB["Firebase\n(Auth, Firestore, Storage, FCM)"]
    SVC --> GM["Gemini API\n(Smart Replies)"]
```

---

## 🚀 Getting Started

1. **Clone the repository**
   ```bash
   git clone https://github.com/your-username/CommuNex.git
   cd CommuNex
   ```

2. **Configure environment variables**
   ```bash
   cp .env.example .env
   ```
   Fill in your `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_UPLOAD_PRESET`, and `GEMINI_API_KEY` in `.env`.

3. **Install dependencies & run**
   ```bash
   flutter pub get
   flutter run
   ```

4. **Deploy Firebase Security Rules & Cloud Functions** *(optional)*
   ```bash
   firebase deploy --only firestore:rules,functions
   ```

---

## 🧪 Testing & CI

```bash
flutter analyze
flutter test
```

GitHub Actions automatically runs `flutter analyze`, `flutter test`, and `flutter build apk --debug` on every push and pull request.
