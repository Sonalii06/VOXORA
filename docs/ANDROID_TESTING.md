# Android test on a real phone

VOXORA is complete only when every **Must** line passes on a real phone with
the full build, not demo mode.

| | |
|---|---|
| Phone and Android version | |
| APK SHA-256 | |
| Tester and date | |

## Before you start

- [ ] `GEMINI_API_KEY` is set in Supabase > Edge Functions > Secrets
- [ ] `com.voxora.app://auth-callback` is in Supabase > Authentication > URL Configuration > Redirect URLs
- [ ] An email address you can open **on the phone**
- [ ] A PDF and a Word (.docx) resume on the phone
- [ ] A quiet room, and the Google app's speech service enabled

One interview makes one Gemini request per question and one for the evaluation.
The app allows each user 120 AI calls a day.

## 1. Installation

| | Do this | Expect | Pass |
|---|---|---|---|
| Must | Compare the APK's SHA-256 with the one from the build | They match | [ ] |
| Must | Install and open it | VOXORA name and icon, dark splash, Welcome page | [ ] |
| Must | Look for a "Demo mode" note | There is none | [ ] |
| | Set the phone to light mode and reopen | No white flash | [ ] |

## 2. Sign up and log in

| | Do this | Expect | Pass |
|---|---|---|---|
| Must | Create an account | A message to check your email | [ ] |
| Must | Tap the link in the email **on the same phone** | VOXORA opens, signed in, at profile setup | [ ] |
| Must | Log out, then log in | Your profile is still there | [ ] |
| Must | Log in with a wrong password | A clear message, no crash | [ ] |
| | Use "Forgot password" and its link | The new password page opens and works | [ ] |

The link must be opened on the phone that asked for it. Supabase's own email
sender allows only a few emails an hour.

## 3. Resume

| | Do this | Expect | Pass |
|---|---|---|---|
| Must | Upload the PDF, then the Word file | Real skills and projects from **your** resume | [ ] |
| | Pick a file that is neither PDF nor Word | Refused with a reason | [ ] |
| | Analyse a public GitHub repository | A summary that matches it | [ ] |

## 4. Microphone

| | Do this | Expect | Pass |
|---|---|---|---|
| Must | Tap Test on the Ready check page | Android asks for permission; your words appear | [ ] |
| Must | Refuse the permission, start an interview | You can type; nothing gets stuck | [ ] |
| | Allow it again in Android settings | Voice works without reinstalling | [ ] |

## 5. Live interview

| | Do this | Expect | Pass |
|---|---|---|---|
| Must | Start an interview | The question is shown and spoken aloud | [ ] |
| Must | Answer aloud | Your words are written down; you can correct them | [ ] |
| Must | Submit | The next question relates to your answer | [ ] |
| Must | Finish every question | The interview ends and is evaluated | [ ] |
| Must | Turn on flight mode, submit, turn it off, retry | Your answer is kept and counted once | [ ] |
| | Press Back | It asks before leaving | [ ] |
| | Take a call or switch apps | It pauses and can resume | [ ] |
| | Leave the screen untouched for two minutes | It stays on | [ ] |

## 6. Results

| | Do this | Expect | Pass |
|---|---|---|---|
| Must | Open the feedback | Six criteria, an overall score, and notes on each answer | [ ] |
| Must | Check the quoted answers | They are what you said | [ ] |
| Must | Do a second interview with weak answers | A clearly lower score | [ ] |

## 7. Persistence

| | Do this | Expect | Pass |
|---|---|---|---|
| Must | Force-stop and reopen VOXORA | Still signed in; both interviews in History | [ ] |
| Must | Force-stop during an interview and reopen | "Continue your interview" resumes it | [ ] |
| Must | Restart the phone | Same | [ ] |
| | Uninstall, reinstall, log in | Interviews and profile return | [ ] |
| | Install a newer APK from the same PC over it | Data kept | [ ] |
| | Delete the account, then try to log in | Refused | [ ] |

## If something fails

Connect the phone by USB with USB debugging on, repeat the step, and save:

```powershell
adb logcat -d > voxora-phone.log
```

Send the step, a screenshot, and that file. It can contain personal details, so
share it only with people you trust.

## Version 1.2

| | Do | Expect | OK |
|---|---|---|---|
| Must | Start a first interview | Asked once to agree to microphone and AI use | [ ] |
| Must | Menu > Practice: answer one question by voice | A mark, feedback, and progress on the topic | [ ] |
| | Try the same question again | The same question, a new mark | [ ] |
| Must | Settings > Download my data | A file you can open | [ ] |
| | Settings > Audio: turn reading aloud off, then try Fast | The next question is silent, then faster | [ ] |
| | Log out on every device, with a second device signed in | Both ask for a login within an hour | [ ] |
