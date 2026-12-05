# UniOne

**All-in-One Smart Campus & Student Companion App** built with Flutter and Firebase.

UniOne brings together academic tracking, productivity tools, AI-powered study assistance, campus announcements, community forums, and portfolio/resume generation in a dark-themed glassmorphism interface tailored for university students and staff (UNIMAS).

---

## Features

### Authentication & Security
- **Role-Based Registration & Login** (`Student` with Matric Number or `Staff` with Staff ID) powered by Firebase Authentication and Cloud Firestore.
- **Password Recovery** via Firebase Auth reset emails.
- **App Lock Verification** supporting a 4-digit security PIN or device biometrics (`local_auth`).

### Home & Staff Control
- **Bento Home Dashboard** displaying user profile summary, live campus update indicator, and quick navigation to every module.
- **Staff Control Panel** (visible for `Staff` accounts) to create, edit, draft, publish, and delete campus news and updates with image or PDF/DOCX attachments stored in Firebase Storage.

### AI Assistance
- **AI Tutor Chat** with Markdown rendering, speech-to-text input, file/image/PDF attachments, and Firestore-backed conversation history (`gemma-3-27b-it` for text and `gemini-2.0-flash` for multimodal prompts).
- **Voice Assistant** for hands-free spoken Q&A using `speech_to_text`.
- **FAQ & Prompt Suggestions** with quick-launch cards for common campus and study topics.

### Campus News & Community
- **Campus Feed** separated into `News` and `Update` tabs with real-time Firestore streams, cover images, and downloadable attachments.
- **Discussion Forums** categorized by `Academic`, `Campus Life`, `Faculty`, `Study Groups`, `Marketplace`, `Lost & Found`, and `Conversation`, with anonymous posting, real-time comments, and author post deletion.

### Productivity Suite
- **Smart Calendar** combining tasks, study plans, and recurring reminders in a unified monthly timeline with priority tags (`High`, `Medium`, `Low`).
- **Study Planner** to organize coursework, assignments, and revision schedules by course code and due date.
- **Personal Reminders** with weekday, daily, or custom day-of-week scheduling.
- **Focus Timer** implementing Pomodoro sessions (`Focus` 25m, `Short Break` 5m, `Long Break` 15m).

### Academic Management
- **Academic Overview** tracking degree name, degree code, academic session, status, credit hours, and current CGPA.
- **CGPA & Target Planner** featuring an interactive semester GPA trend chart (`fl_chart`), automatic CGPA recalculation from semester results, target GPA goals, and per-course assessment carry-mark tracking.
- **Timetable Management** with a weekly (`MON`–`SUN`) schedule view and class/venue/time editing.
- **Study Materials & Lecture Notes** to manage enrolled courses and upload/open course files via Firebase Storage.

### Profile, Achievements & Resume Generator
- **User Profile & Portfolio** with gallery avatar upload (Base64 stored in Firestore) and recent awards/certificates overview.
- **Achievements Manager & Preferences** to log awards and certificates (`Academic`, `Competition`, `Coursework`, `Volunteerism`) and customize display/notification preferences.
- **PDF Resume Generator** (`pdf` & `printing`) with **Corporate** and **Creative** templates compiled directly from profile and achievement records.

---

## Tech Stack

- **Framework:** Flutter (Dart SDK `^3.10.0`)
- **State Management:** `provider`
- **Backend Services:** `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`
- **AI & Networking:** `http`, `dio`, `flutter_markdown`
- **Device & Files:** `local_auth`, `speech_to_text`, `permission_handler`, `image_picker`, `file_picker`, `url_launcher`
- **Visualization & PDF:** `fl_chart`, `pdf`, `printing`, `intl`

---

## Project Structure

```text
lib/
├── main.dart                        # App entry point, Firebase init, Provider & routes
├── firebase_options.dart            # FlutterFire platform configuration
├── app_background.dart              # Animated dark theme background
├── glass_container.dart             # Reusable frosted-glass UI container
├── widgets/
│   └── bottom_nav_bar.dart          # Shared bottom navigation bar widget
│
├── splash_screen.dart               # Startup splash screen
├── login_page.dart                  # Email/password login
├── registration_page.dart           # Student/Staff registration
├── forgot_password_page.dart        # Password reset screen
├── lock_selection_page.dart         # PIN / Biometric lock setup
├── security_verification_page.dart  # Post-login PIN / Biometric check
│
├── home_page.dart                   # Main bento dashboard
├── user_profile_screen.dart         # Profile, avatar upload, and portfolio summary
├── achievements_screen.dart         # Earned awards & certificates list
├── add_new_achievement_screen.dart  # Create award/certificate entries
├── manage_preferences_screen.dart   # Portfolio visibility & notification settings
├── generate_resume_screen.dart      # Corporate & Creative PDF resume builder
│
├── ai_assistance_page.dart          # AI hub (Voice, Chat, FAQ, suggestions)
├── chat_screen.dart                 # Multimodal AI chat & Firestore history drawer
├── talk_with_ai_screen.dart         # Voice assistant screen
├── faq_page.dart                    # Interactive FAQ prompt grid
├── voice_service.dart               # Speech-to-text & microphone permission wrapper
│
├── news_page.dart                   # Campus News & Updates feed
├── news_detail_page.dart            # Article view with attachments
├── admin_news_management_page.dart  # Staff console for announcements
├── community_page.dart              # Student discussion forums list
├── create_forum_page.dart           # Create new discussion topic
├── forum_detail_page.dart           # Discussion thread & comments
│
├── dashboard_screen.dart            # Productivity suite hub
├── task_provider.dart               # ChangeNotifier syncing tasks, plans & reminders
├── calendar_screen.dart             # Monthly Smart Calendar & unified timeline
├── study_plan_list_screen.dart      # Study plans list
├── study_planner_screen.dart        # Create/edit study plans
├── reminders_screen.dart            # Recurring reminders manager
├── pomodoro_timer.dart              # Pomodoro Focus Timer
│
├── academic_management_screen.dart  # Academic overview & navigation
├── set_target_screen.dart           # GPA trend chart, past results & target GPA
├── set_target_result_screen.dart    # Semester goal & course target selector
├── course_assessment_screen.dart    # Course carry marks & target grade tracker
├── timetable_screen.dart            # Weekly class timetable
├── edit_timetable_screen.dart       # Add/edit/delete class slots
├── study_material_screen.dart       # Course list management
├── course_detail_screen.dart        # Course details & lecture notes link
├── lecture_notes_screen.dart        # Per-course uploaded files list
└── add_file_screen.dart             # Upload course materials to Firebase Storage
```

---

## Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `^3.10.0`)
- A configured Firebase project (Authentication, Cloud Firestore, and Firebase Storage enabled)
- A Google Generative Language API key for the AI chat and voice features

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/dylJai/UniOne.git
   cd UniOne
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase & API Keys**
   - Ensure `lib/firebase_options.dart` and platform config files (such as `android/app/google-services.json`) match your Firebase project.
   - Copy `env.example.json` to `env.json` (ignored by Git) and set your Google Generative Language API key:
     ```bash
     cp env.example.json env.json
     ```

4. **Run the app**
   ```bash
   flutter run --dart-define-from-file=env.json
   ```
