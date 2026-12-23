# Ortak Hesap

**GitHub repository:** https://github.com/ilhanunal/Ortak-Hesap
**A shared-expense mobile app for students who live, study or travel together.**
Log who paid, split it fairly, and always know who owes whom.

> MTM4681 Mobile Programming &middot; Milestone 1 (design) and **final project** (working app) &middot; **Team 5**

| Try the app | Link |
|---|---|
| Web version (any browser, also on iPhone) | https://ortak--hesap.web.app |
| Project video (5 min) | https://drive.google.com/file/d/1lX9SJ7MszFcTNZYKbH7l2OhpeuNAKTax/view |
| Final report (PDF) | [docs/04_Final_Report.pdf](docs/04_Final_Report.pdf) |
| Android APK (direct download) | https://github.com/ilhanunal/Ortak-Hesap/releases/download/v1.0/OrtakHesap.apk |

---

## Contributors

| Name | Role in this milestone | GitHub |
|---|---|---|
| Hakan İnce | Design, documentation | https://github.com/incehakan1908-bit |
| İlhan Ünal | Design, documentation | https://github.com/ilhanunal |

This is a team submission (Team 5). Each member commits from their own GitHub account. In the final project the app was built on top of the Milestone 1 design.

## Project summary

Ortak Hesap is built with **Flutter** and follows **Material 3**. Students create a group (flat, dorm room, trip), add expenses with a few taps, choose an equal or custom split, and the app shows the minimal set of payments needed to settle up. Key screens: onboarding and sign-in, my groups, create/join group, group detail, add expense, balances and settle up, activity feed, spending insights, profile and settings. Data is shared in real time between the members' phones through Firebase, and the app works in **Turkish and English**.

## Figma links

| Deliverable | Link | View access for instructor |
|---|---|---|
| Wireframes (14 screens, clickable) | [Figma - Ortak Hesap Wireframes](https://www.figma.com/design/7qLkitp03UVHnm8bihpD8y) | Anyone with the link can view |
| Mockups (14 screens, Material 3) | [Figma - Ortak Hesap Mockups and Prototype, page "Mockups"](https://www.figma.com/design/Lp0KlXl0ggJ9jWSF42ItWa) | Anyone with the link can view |
| Prototype (clickable flow) | [Figma - same file, page "Prototype"](https://www.figma.com/design/Lp0KlXl0ggJ9jWSF42ItWa?node-id=3-239) | Anyone with the link can view |

How to try the prototype: open the Prototype page, press **Present** (play button) and choose the flow **"Main flow (start at onboarding)"**. Transitions used: push (forward / back), move-in from the bottom (FAB and custom split sheet) and dissolve (tabs and dialogs).

## Deliverables and status

| # | Deliverable | File / link | Status |
|---|---|---|---|
| 1 | Design justification (PDF, 2 pages) | [docs/01_Design_Justification.pdf](docs/01_Design_Justification.pdf) | Done |
| 2 | User flow diagram (PDF) | [docs/02_User_Flow.pdf](docs/02_User_Flow.pdf) | Done |
| 3 | Wireframes (Figma) | see Figma links, preview: [design/wireframes-overview.png](design/wireframes-overview.png) | Done |
| 4 | Mockups (Figma) | see Figma links, preview: [design/mockups-overview.png](design/mockups-overview.png) | Done |
| 5 | Prototype (Figma) | see Figma links (page "Prototype") | Done |
| 6 | Architecture and protocols (PDF) | [docs/03_Architecture_and_Protocols.pdf](docs/03_Architecture_and_Protocols.pdf) | Done |

## The app

Ortak Hesap is a working Flutter app (Android and web) that implements the screens S1a-S9 of the Figma prototype and adds cloud sync, spending insights, languages, currencies and notifications. The source code is in the [`app/`](app) folder.

### What works today

- **Sign in with Firebase Authentication:** e-mail and password, and "Continue with Google". Three-slide onboarding.
- **Groups shared in the cloud:** a list with the balance of each group and an overall balance. Create a group (the app generates an invite code, an invite link and a QR code) or join one with a code. Every member sees the same data in real time (Cloud Firestore), on Android and in the browser.
- **Leave a group:** a member can leave from the Members sheet, but only when their balance is settled. The check is also enforced by the Firestore security rules.
- **Expenses:** add an expense with amount, description and payer. Split it equally between the selected members, or with custom amounts. A custom split can only be applied when the amounts add up to the total; until then the app shows how much is "left to assign".
- **Balances and settling up:** every balance is calculated from the expenses, never typed in by hand. The app suggests the smallest set of payments, lets you mark a payment as paid after a confirmation dialog, and shows "All settled up" when nobody owes anything.
- **Insights:** a 7-day spending chart, who paid this month, a monthly budget per group with an end-of-month forecast, and totals in other currencies.
- **Language:** English or Turkish (Profile -> Language). Dates, numbers and all texts follow the chosen language. The first start uses the language of the phone.
- **Currency:** Turkish lira, US dollar, euro or British pound (Profile -> Currency). Amounts are converted with the daily rates of the free Frankfurter API; the last rates are saved for offline use. Expenses are always stored in lira, so changing the currency never changes the data.
- **Notifications:** switch them on in Profile. You are notified when a member joins or leaves a group, adds an expense, pays you, or records a payment you made. Your own actions never notify you.
- **Automatic reminders:** a debt reminder ("you owe money") and a credit reminder ("friends owe you money"), each set to off, daily or weekly in Profile.
- **Activity feed** with filters, and a **profile** with language, currency, theme (system / light / dark), notifications and reminders.
- **Works offline (Android):** Firestore keeps a local copy, so the app opens and shows the last data without a connection. The web version needs a connection.
- **Exact money:** amounts are stored as integers in kuruş, so rounding never loses a cent.
- **Accessibility:** the direction of a debt is shown with an arrow, a sign and a text label, never by colour alone.

### Screenshots

| | | |
|---|---|---|
| ![Onboarding](docs/screenshots/01-entrance.jpeg) | ![Sign in](docs/screenshots/02-sign-in.jpeg) | ![My Groups](docs/screenshots/03-groups.jpeg) |
| Onboarding | Sign in | My Groups |
| ![Group detail](docs/screenshots/04-group-detail.jpeg) | ![Add expense](docs/screenshots/05-add-expense.jpeg) | ![Custom split](docs/screenshots/06-custom-split.jpeg) |
| Group detail | Add expense | Custom split |
| ![Balances](docs/screenshots/07-balances.jpeg) | ![Activity](docs/screenshots/08-activity.jpeg) | ![Profile](docs/screenshots/09-profile.jpeg) |
| Balances and settle up | Activity | Profile |

The screenshots above are from the Milestone 1 build; the language, currency and notification settings were added to the Profile screen afterwards.

### Planned

QR scanning, receipt photos and more screen animations.

### Limitations

- **Notifications without a server:** the project uses the free Firebase plan, which has no Cloud Functions, so there is no push message while the app is completely closed. Notifications appear while the app is running (open or in the background). On **Android**, the daily/weekly reminders are scheduled with the system and also appear when the app is closed. In the **browser**, reminders appear while the page is open; on an iPhone the web app must first be added to the Home Screen.
- Exchange rates need an internet connection at least once. Without any saved rate the currency stays on Turkish lira.
- Profile -> **Reset demo data** only recreates the sample groups loaded with "Load demo data"; groups you created yourself are not touched.

### How to run it

Requirements: Flutter SDK 3.50 (Dart 3.14) and Chrome or an Android phone. Use a folder path **without spaces or Turkish characters** (for example `C:\src`). The Firebase configuration of the project is included, so the app connects to the shared cloud data right away.

```bash
git clone https://github.com/ilhanunal/Ortak-Hesap.git
cd Ortak-Hesap/app
flutter pub get
flutter run -d chrome
```

Create an account with any e-mail and a password of 6 or more characters (or use Google), then create a group and share the invite code with a second account to see the sync.

```bash
flutter test      # unit and widget tests
flutter analyze   # static analysis (no issues expected)
flutter build apk --release   # APK for an Android phone
flutter build web --release   # web version (Firebase Hosting)
```

The Turkish texts live in `app/lib/l10n/tr.dart`; the test `l10n_test.dart` fails if a text used in the code has no Turkish translation.

### Technology

| Area | Choice |
|---|---|
| Framework | Flutter 3.50, Dart 3.14, Material 3 |
| Architecture | MVVM with a repository layer, see [docs/03_Architecture_and_Protocols.pdf](docs/03_Architecture_and_Protocols.pdf) |
| State management | `provider` with `ChangeNotifier` ViewModels |
| Navigation | `go_router` (sign-in redirect, bottom tabs, nested routes) |
| Cloud | Firebase Authentication (e-mail, Google), Cloud Firestore with security rules, Firebase Hosting (web) |
| Local data | Firestore offline cache, `shared_preferences` (settings, saved exchange rates) |
| Exchange rates | Frankfurter API over HTTPS (`http`) |
| Notifications | `flutter_local_notifications` (Android and web) |
| Other packages | `intl` (dates and numbers in two languages), `google_fonts`, `qr_flutter` |

How the code is organised (`app/lib`):

```
app/            router, theme, settings (language, currency, reminders), navigation
core/           money (kuruş, equal split) and debt simplification, insights
data/           models, repository interface, Firebase and local repositories,
                exchange rates, storage
features/       auth, groups, expenses, balances, activity, insights, profile
                (each with view/ and viewmodel/)
l10n/           Loc (language and currency formatting) and the Turkish texts
notifications/  notification controller and the system notifier
ui/             shared widgets
```


## Architecture at a glance

- **Pattern:** MVVM (Model-View-ViewModel) with a Repository layer; `provider` + `ChangeNotifier` for state.
- **Layers:** View (Flutter widgets) -> ViewModel -> Repository interfaces -> data sources (Firebase Auth, Cloud Firestore, exchange-rate API, local notifications, share).
- **Key protocols and interfaces:** HTTPS/TLS, OAuth 2.0 / OpenID Connect (Google sign-in), Cloud Firestore real-time listeners with offline cache and security rules, REST over HTTPS (exchange rates), local notifications, share sheet. Firebase Cloud Messaging and App Links were part of the Milestone 1 plan; they were left out of the final app because they need a paid plan or a verified domain.
- **Model layer logic:** integer money in kuruş, fair equal-split rounding, greedy debt simplification (at most n-1 payments).

Details, diagrams and the full protocol table are in [docs/03_Architecture_and_Protocols.pdf](docs/03_Architecture_and_Protocols.pdf).

## Repository structure

```
ortak-hesap/
├── README.md
├── docs/
│   ├── 01_Design_Justification.pdf
│   ├── 02_User_Flow.pdf
│   ├── 03_Architecture_and_Protocols.pdf
│   ├── 04_Final_Report.pdf
│   └── src/                      # editable sources of the PDFs (HTML)
│       ├── design-justification.html
│       ├── user-flow.html
│       ├── architecture-protocols.html
│       └── final-report.html
├── design/
│   ├── wireframes-overview.png   # preview of the Figma wireframes
│   └── mockups-overview.png      # preview of the Figma mockups
└── app/                          # the Flutter project
    ├── lib/                      # source code (see above)
    ├── test/                     # unit and widget tests
    ├── tool/gen_tr.py            # writes lib/l10n/tr.dart
    ├── firestore.rules           # Firestore security rules
    └── firebase.json             # Firebase Hosting and rules setup
```

The editable design work stays in Figma (links above).

## Design at a glance

- **Design language:** Material 3, light and dark theme
- **Seed colour:** deep teal `#0B6B63`; debts use terracotta `#9A4521` (red is reserved for errors)
- **Typography:** Plus Jakarta Sans (headings) and Inter (body, amounts with tabular figures); full Turkish character support
- **Navigation:** 3-tab bottom navigation bar and an extended FAB "Add expense"
- **Accessibility:** WCAG 2.1 AA contrast, 48 dp touch targets, never colour alone to express debt direction

See the design justification PDF for the reasoning behind each choice.

## Course information

- Course: MTM4681 Mobile Programming, Yıldız Technical University
- Milestone 1 (design and architecture): due 12 November 2026, 23:00; submitted as an archive on online.yildiz.edu.tr (Team 5)
- Final project (due 23 December 2026, 23:45): working app, this repository, final report and project video; archive `Team5_MTM4681_final.zip` on online.yildiz.edu.tr
