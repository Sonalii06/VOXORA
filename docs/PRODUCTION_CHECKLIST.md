# Production readiness checklist

Checked against the code and the live project on 29 December 2026, for
version 1.2.0. **Done** means built and covered by automated checks; it does
not mean tested on a phone, which is tracked in
[ANDROID_TESTING.md](ANDROID_TESTING.md).

## Status by section

| # | Section | Done | Not done |
|---|---|---|---|
| 1 | Authentication | Sign-up, login, password reset, session refresh, log out here or everywhere, account deletion | Google sign-in. Email verification is built but switched off in Supabase until an email sender is added |
| 2 | Resume | PDF and Word upload to private storage, text and scanned pages read by AI, skills, projects, experience, education, size and type checks, replace, delete | Editing the extracted details by hand |
| 3 | Interview engine | AI questions from role, topic, resume, and repository; viva, technical, HR and behavioural, project defence; follow-ups, timer, pause, resume, end, autosave, recovery | |
| 4 | Evaluation | Score and feedback per answer, six rubric scores, missing concepts, stronger answer, strengths, improvements, overall score | Checking AI marks against human examiners |
| 5 | Voice | Speech in and out, permission, listening indicator, cancel, interruption handling, typing fallback, speed and read-aloud settings | Tests on several phones and with Bluetooth |
| 6 | GitHub | Link checks, public repositories, structure, key files, dependencies, questions, size limits | Private repositories |
| 7 | Practice | AI questions by topic and difficulty, timed mode, marking, explanations, correct or not, retry, history, progress per topic | |
| 8 | Dashboard and analytics | Everything is calculated from the user's own stored sessions | |
| 9 | Feedback and reports | Saved report for every interview, per-answer review, delete | PDF export |
| 10 | Profile and settings | Skills, projects, interview defaults, voice, text size, notifications, data download, deletion | Settings stay on the device; only profile and results sync |
| 11 | Backend and database | Row-level security, private files, server-side secrets, input checks, daily limit, retries, repeat-safe requests, timeouts, indexes, Supabase logs | Automatic backups (need a paid Supabase plan), alerts, load test |
| 12 | Security and privacy | No secrets in the app or Git, HTTPS only, file checks by content, no audio stored, privacy policy, terms, consent before the first answer | Legal review; encrypted storage of the login token (it is in the app's private storage) |
| 13 | UI and UX | Loading, empty, and error states, back button, confirmations, reduced motion, five screen sizes at two text sizes | Light theme (dark by design), a screen reader pass on a phone |
| 14 | Performance | Limited queries, offline messages, reconnecting to an open interview | Measurements on a low-end phone |
| 15 | Testing | App, server, and database tests; APK start-up on an Android emulator | Full interview on real phones, upgrade test, load test |
| 16 | Release | APK and AAB build with checksums, optional release signing, no demo mode in release builds | Release key, crash reporting, Play Console account and listing |

## Design rules

| Avoid | Status |
|---|---|
| Purple or pink gradient heroes | None. The palette is black, white, and one red |
| Pill badges ("New", "AI-powered") | None. Chips have square corners; decorative labels above titles removed |
| Fake operating system windows | None |
| Generic icons (lightning, rocket, shield, globe, star) | None. Rounds use drawn dot symbols |
| Cards everywhere | Only things you can tap, or that need attention, are boxed. The rest are open sections |
| Background grids | Removed, with the glow and the unlit dots behind the wave |
| Generic AI copy | Replaced with statements of what each thing does |

## Before a public launch

1. Work through ANDROID_TESTING.md on at least two phones.
2. Create the release key (RELEASE.md) and add it as GitHub secrets.
3. Add an email sender in Supabase, then switch "Confirm email" back on.
4. Move Gemini to a paid plan: on the free plan Google may use the content.
5. Have the privacy policy and terms reviewed, and publish them on a web page.
6. Set up backups.
7. Fill in the Play listing ([PLAY_STORE.md](PLAY_STORE.md)).
