# Windows setup for Android builds

Windows 10 or 11, 64-bit, with about 30 GB free and 8 GB of memory (16 GB is
more comfortable). Allow an hour or so, mostly downloads.

| Part | Version | How you get it |
|---|---|---|
| Git | 2.23 or newer | Step 1 |
| Flutter | 3.50.4 (3.50.0 is the oldest that works) | Step 2 |
| Android SDK | Platform 36, NDK 28.2.13676358, CMake | Step 3 |
| Java | 17 or newer | Comes with Android Studio. Do not install it separately |
| Gradle | 9.5.0 | Downloads itself on the first build. Do not install it |

Run the commands in a normal PowerShell window, not as administrator.

## 1. Git

```powershell
winget install --id Git.Git -e
```

Close PowerShell and open it again.

## 2. Flutter

```powershell
mkdir C:\dev -Force
cd C:\dev
curl.exe -LO https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.50.4-stable.zip
(Get-FileHash flutter_windows_3.50.4-stable.zip).Hash
```

The hash must be
`E0A7CFFFF696D6ECB906D4D67B1366A2B35889927F833C47AA994266693BECE2`. Then:

```powershell
tar -xf flutter_windows_3.50.4-stable.zip
[Environment]::SetEnvironmentVariable('Path', 'C:\dev\flutter\bin;' + [Environment]::GetEnvironmentVariable('Path','User'), 'User')
```

Open a new PowerShell window and check with `flutter --version`.

Already have Flutter? Run `flutter upgrade` instead.

## 3. Android Studio and SDK

```powershell
winget install --id Google.AndroidStudio -e
```

1. Open Android Studio once and finish the setup wizard with **Standard**.
2. On the welcome screen choose **More Actions > SDK Manager**.
3. **SDK Platforms** tab: tick **API Level 36**.
4. **SDK Tools** tab: tick **Show Package Details**, then
   - Android SDK Build-Tools: the newest 36 version
   - NDK (Side by side): **28.2.13676358**
   - CMake: the newest version
   - Android SDK Command-line Tools (latest)
   - Android SDK Platform-Tools
5. **Apply**, and wait for it to finish.

Use an SDK folder without spaces. If your Windows user name has a space, choose
`C:\dev\Android\Sdk` in the wizard, then run
`flutter config --android-sdk C:\dev\Android\Sdk`.

```powershell
flutter doctor --android-licenses
```

Answer `y` to each question.

## 4. Java

Flutter uses the Java inside Android Studio. If `flutter doctor -v` shows a
different one and the build complains about Java:

```powershell
flutter config --jdk-dir "C:\Program Files\Android\Android Studio\jbr"
```

## 5. Developer Mode

```powershell
start ms-settings:developers
```

Turn **Developer Mode** on. Flutter plugins need it to create links.

## 6. Project folder

Keep the project in a short path without spaces and outside OneDrive, such as
`C:\dev\voxora`, on the same drive as your Windows user folder.

## 7. Check

```powershell
flutter doctor -v
```

**Flutter** and **Android toolchain** need green ticks. Visual Studio is only
for Windows desktop apps; ignore it.
