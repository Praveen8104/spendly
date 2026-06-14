---
name: flutter-toolchain-setup
description: How Flutter/Android toolchain is installed on this machine for Spendly_V2
metadata: 
  node_type: memory
  type: reference
  originSessionId: d47bad74-e95f-41b1-8342-b8fe59907dc5
---

Flutter was installed manually on 2026-06-14 (not via Android Studio):
- Flutter SDK 3.44.2 / Dart 3.12.2 at `~/development/flutter`
- Android SDK at `~/Android/Sdk` (Java 17 system JDK). cmdline-tools installed at `~/Android/Sdk/cmdline-tools/latest`; all SDK licenses accepted.
- PATH + ANDROID_HOME are exported in `~/.zshrc`. `flutter doctor` shows Flutter ✓, Android toolchain ✓, Connected device ✓. Chrome/Linux-desktop targets are red and intentionally ignored (Android-first).

To run flutter in a non-login shell, prefix: `export PATH="$HOME/development/flutter/bin:$PATH"; export ANDROID_HOME="$HOME/Android/Sdk"`.

Related: [[spendly-v2-project]].
