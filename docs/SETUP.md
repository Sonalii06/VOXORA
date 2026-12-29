# Setting up VOXORA

The app has two modes, chosen when it is built:

| Mode | When | What works |
|---|---|---|
| Demo | No backend settings (release builds also need `--dart-define=DEMO=true`) | Fixed practice questions, voice or typing, no scoring, no accounts. Sample data is labelled. |
| Full | `config/voxora.json` supplied | Accounts, sync, AI questions, evaluation, resume and repository analysis |

## 1. Server settings (once per Supabase project)

**Secrets** (Dashboard > Edge Functions > Secrets):

| Name | Required | Purpose |
|---|---|---|
| `GEMINI_API_KEY` | Yes | From Google AI Studio. Never put it in the app or in Git. |
| `GEMINI_MODEL` | No | Defaults to `gemini-3.1-flash-lite` |
| `DAILY_AI_LIMIT` | No | AI calls per user per day. Defaults to 120 |
| `GITHUB_TOKEN` | No | Raises GitHub's request limit. Use a token with no scopes. |

**Email links** (Dashboard > Authentication > URL Configuration):

- Site URL: the address where the web app is hosted.
- Redirect URLs: that same address, `http://localhost:*` for development, and
  `com.voxora.app://auth-callback` for Android.

Until a custom SMTP server is added, Supabase sends only a few emails an hour,
which is enough for testing but not for launch.

## 2. App settings

Copy `config/voxora.example.json` to `config/voxora.json` and fill in the
project URL and **publishable** key (Dashboard > Project Settings > API Keys).
The file is ignored by Git. Both values are safe inside the app because access
is controlled by sign-in and row-level security. Never use the service-role key.

```
flutter run --dart-define-from-file=config/voxora.json
```

## 3. Using a different Supabase project

```
supabase link --project-ref YOUR-REF
supabase db push
supabase functions deploy voxora
supabase secrets set GEMINI_API_KEY=...
```

## 4. Tests

```
flutter analyze
flutter test
deno test --allow-env supabase/tests/handlers_test.ts
supabase/tests/run_security_tests.sh      # needs a local PostgreSQL
```

## Privacy

Answers, resumes, and the repository files that are read go to Google Gemini.
On Gemini's free tier Google uses that content to improve its products; on the
paid tier it does not. Use the paid tier before inviting real users. Audio is
turned into text by the phone or browser's own speech service (Google's, on
most Android phones and Chrome) and is never sent to the VOXORA server.
