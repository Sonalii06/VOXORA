# VOXORA progress

Last updated: 24 December 2026

## Status: NOT COMPLETE

The Android APK and AAB build on GitHub, and the APK installs and stays open on
an emulator. The first APK also opened on real phones, where sign-up and
email links worked. No real Gemini request has succeeded yet: the key was
missing. VOXORA is complete only when every **Must** line in
docs/ANDROID_TESTING.md passes on a real phone.

## Completed

- Supabase project in Mumbai: schema, row-level security, private resume
  storage, and the `voxora` Edge Function, all deployed
- Email accounts: sign up, log in, reset password, log out, delete account
- First-run profile setup; profile synced to the account
- Resume upload (PDF) with server-side extraction
- Public GitHub repository analysis
- Preferences, briefing, and microphone check
- Live interview: spoken questions, speech recognition, typed fallback,
  adaptive follow-ups, hints, pressure timer, pause, resume, retry
- Evaluation on six fixed criteria. The overall score is their average, worked
  out by the server. An incomplete evaluation is rejected, never filled in
- Feedback per answer, History, and Performance from the same records
- The fixed score of 82 is gone. Demo interviews are saved as "Not scored"
- Dot-matrix redesign (24 December): new tokens, Doto numerals, a voice-wave
  signature, glyphs per interview type, dot meters and charts, motion that
  respects Reduce motion, a permanent sidebar on desktop, and a new icon and
  splash. Every screen is tested at five window sizes and two text sizes
- Trend bars now start at 0; the greeting follows the time of day
- Android release audit (24 December): account links no longer change the page
  behind the sign-in library's back; no white flash when the phone is in light
  mode; Gradle asks for 4 GB instead of 8 GB; guard tests for all of it
- Android permissions, account links, icon, splash screen, release signing

## Architecture

```
Flutter app ── reads own rows (row-level security) ──> Supabase PostgreSQL
     └──────── interview actions, signed in ─────────> `voxora` Edge Function
                                                        ├─> Gemini
                                                        ├─> GitHub (public API)
                                                        └─> writes questions, answers, scores
```

- `lib/core/services`: contracts and models. `lib/core/mock`: demo versions.
- `lib/core/backend`: real versions, installed by `main()` when configured.
- `lib/features/interview/application/live_interview_controller.dart`: the
  interview state machine. Every answer is stored before the next question.
- `supabase/functions/voxora`: `gemini.ts` is the only file that knows Gemini.
- Users can read their results but only the server can write them, so a score
  cannot be forged from the app.

## Version 1.2 (29 December 2026)

- Practice mode: one question at a time, marked straight away, with history
  and progress per topic. Two new server actions and one table.
- Word resumes; experience and education shown; missing concepts per answer.
- Privacy policy, terms, agreement at sign-up, consent before the first answer.
- Data download, log out everywhere, speaking speed, read-aloud switch.
- Release builds without server settings refuse to start in demo mode.
- Design pass: grid, glow, decorative labels, pills, and non-tappable boxes
  removed.

Status against the 16-section checklist: docs/PRODUCTION_CHECKLIST.md.

## Test results

| Check | Result |
|---|---|
| `flutter analyze` | No issues |
| `flutter test` | 144 passed |
| Server tests (`deno test`) | 20 passed |
| Database security tests (PostgreSQL 16) | 37 passed |
| User isolation on the live database | Passed, then rolled back |
| `flutter build web --release` | Succeeded, demo and full |
| Dart code compiled to Android machine code (arm64, arm, x64) | Succeeded, with the backend address inside |
| Android icons, themes, and splash compiled with `aapt2` | Succeeded |
| `flutter build apk` / `appbundle` | Succeeded on GitHub, run 51599116067, commit 09b219b |
| Android emulator (API 35) | Installs, opens, and stays open for 25 seconds with no crash |
| Real Android phone | First build opened; sign-up, email link, and login worked. Version 1.2 **not tested** |
| Real AI interview on the live server | Worked on 28 December 2026: questions, answers, six rubric scores (version 1.1) |
| Version 1.2 on the live server | **Not tested** until the new migration and function are deployed |
| Windows | **Not tested**. The script passes a Windows PowerShell 5.1 compatibility check and runs in PowerShell 7 on Linux |

## Needed from the owner

1. Approval to apply `20261229000100_practice_and_resume_details.sql` and deploy
   the `voxora` function. Do this **before** installing a 1.2 build: the app
   reads the new columns.
2. A test on a real phone (docs/ANDROID_TESTING.md)

## Known limitations

- Speech recognition uses the device's own service. In browsers it works best
  in Chrome and Edge; elsewhere answers may have to be typed.
- Only text is evaluated. Tone, accent, and pace are not.
- Public GitHub repositories only, up to 14 key files read.
- No Google sign-in, push notifications, or light theme.
- Tablets below 1100 wide use the phone navigation bar.
- The built-in email sender allows about two emails an hour. "Confirm email" is
  off for testing; add an SMTP sender and turn it back on before launch.
- Each GitHub build has a new test signature, so uninstall the old app first.
- Settings are stored per device; profile and interviews sync.
- `RoutePlaceholder` is no longer used and can be removed by the team.

## Next steps

1. Deploy the server part, then install the APK from the GitHub run
2. Work through docs/ANDROID_TESTING.md on a phone
3. Fix what that finds, then create the release key and the Play AAB
4. Before inviting users: paid Gemini tier, custom email sender, legal
   review of the policies. Full list: docs/PRODUCTION_CHECKLIST.md
