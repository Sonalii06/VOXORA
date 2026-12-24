# VOXORA progress

Last updated: 24 December 2026

## Status: NOT COMPLETE

The code for the full journey is written and its automated tests pass. No APK
has been built, nothing has run on a phone, and no real Gemini request has been
made. VOXORA is complete only when every **Must** line in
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

## Test results

| Check | Result |
|---|---|
| `flutter analyze` | No issues |
| `flutter test` | 115 passed |
| Server tests (`deno test`) | 17 passed |
| Database security tests (PostgreSQL 16) | 32 passed |
| User isolation on the live database | Passed, then rolled back |
| `flutter build web --release` | Succeeded, demo and full |
| Dart code compiled to Android machine code (arm64, arm, x64) | Succeeded, with the backend address inside |
| Android icons, themes, and splash compiled with `aapt2` | Succeeded |
| `flutter build apk` / `appbundle` | **Not built**: the build workspace cannot reach Google's Android downloads |
| Android device or emulator | **Not tested** |
| Real Gemini request | **Not tested**: no key yet |
| Sign-up against the live project | **Not tested** |
| Windows | **Not tested**. The script passes a Windows PowerShell 5.1 compatibility check and runs in PowerShell 7 on Linux |
| GitHub build and emulator workflow | **Not run**: it needs a push |

## Needed from the owner

1. `GEMINI_API_KEY` as an Edge Function secret
2. Site URL and redirect URLs in Supabase Authentication (docs/SETUP.md)
3. An Android build on a PC (docs/WINDOWS-SETUP.md), or on GitHub, where
   pushing a `feature/` branch builds it

## Known limitations

- Speech recognition uses the device's own service. In browsers it works best
  in Chrome and Edge; elsewhere answers may have to be typed.
- Only text is evaluated. Tone, accent, and pace are not.
- PDF resumes only; public GitHub repositories only, up to 14 key files read.
- No Google sign-in, push notifications, or light theme.
- Tablet and desktop use the phone navigation bar.
- Settings are stored per device; profile and interviews sync.
- `RoutePlaceholder` is no longer used and can be removed by the team.

## Next steps

1. Build the APK and AAB; fix anything the first Gradle build reports
2. Add the Gemini key and work through docs/ANDROID_TESTING.md on a phone
3. Fix what that finds, then create the release key and the Play AAB
4. Before inviting users: paid Gemini tier, custom email sender, privacy policy
