# Adds read-aloud to the phone app (Android and iOS).
#
# Run this once on a computer that can reach pub.dev:
#
#     powershell -ExecutionPolicy Bypass -File scripts\add-phone-read-aloud.ps1
#
# What it does:
#   1. Adds the flutter_tts package to mobile/pubspec.yaml.
#   2. Writes mobile/lib/widgets/speaker_native.dart, the phone version of the speaker.
#   3. Points mobile/lib/widgets/speaker.dart at it for phones.
#   4. Runs the analyzer and the app tests.
#
# It is safe to run again: a step that is already done is skipped.
# It changes nothing outside the mobile folder and prints what it did.

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$mobile = Join-Path $root 'mobile'
$widgets = Join-Path $mobile 'lib\widgets'
$utf8 = [Text.UTF8Encoding]::new($false)

function Step($text) { Write-Host "`n== $text" -ForegroundColor Cyan }
function Fail($text) { Write-Host "`nFAILED: $text" -ForegroundColor Red; exit 1 }

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { Fail 'flutter is not on the PATH.' }
if (-not (Test-Path (Join-Path $mobile 'pubspec.yaml'))) { Fail "Cannot find $mobile\pubspec.yaml." }

# ---- 1. The package ----
Step '1/4 Adding the flutter_tts package'
$pubspec = Get-Content (Join-Path $mobile 'pubspec.yaml') -Raw
if ($pubspec -match '(?m)^\s+flutter_tts:') {
    Write-Host 'Already in pubspec.yaml.'
} else {
    Push-Location $mobile
    try {
        flutter pub add flutter_tts
        if ($LASTEXITCODE -ne 0) { Fail 'flutter pub add flutter_tts failed. Check that this computer can reach pub.dev, then run the script again.' }
    } finally { Pop-Location }
}

# ---- 2. The phone speaker ----
Step '2/4 Writing speaker_native.dart'
$native = @'
import 'dart:io' show Platform;

import 'package:flutter_tts/flutter_tts.dart';

/// Speaks with the phone's own text-to-speech voices. Nothing is sent anywhere: the voice runs on the device.
///
/// A line is spoken only when the phone has a voice for its language. A phone with no Hebrew voice
/// says nothing for a Hebrew line, which is better than reading Hebrew in a voice that cannot.
class Speaker {
  const Speaker._();

  static final FlutterTts _tts = FlutterTts();
  static bool _ready = false;

  // Lines wait their turn, one after another. Stopping bumps the generation so that waiting lines are dropped.
  static Future<void> _queue = Future<void>.value();
  static int _generation = 0;

  /// Only phones: the plugin is not set up for the other platforms here.
  static bool get available => Platform.isAndroid || Platform.isIOS;

  /// Speaks after anything already being said, a little slower than usual.
  /// [language] is a BCP 47 tag such as he-IL or en-US.
  static void speak(String text, {String language = 'he-IL'}) {
    if (!available || text.trim().isEmpty) {
      return;
    }
    final generation = _generation;
    _queue = _queue.then((_) async {
      if (generation != _generation) {
        return;
      }
      try {
        if (!_ready) {
          await _tts.awaitSpeakCompletion(true);
          await _tts.setSpeechRate(0.45);
          _ready = true;
        }
        final voice = await _tts.isLanguageAvailable(language);
        // Android answers true, iOS answers 1.
        if (voice != true && voice != 1) {
          return;
        }
        await _tts.setLanguage(language);
        await _tts.speak(text);
      } catch (_) {
        // A voice that fails must never interrupt the learner.
      }
    });
  }

  static void stop() {
    if (!available) {
      return;
    }
    _generation++;
    _tts.stop().catchError((_) {});
  }
}
'@
[IO.File]::WriteAllText((Join-Path $widgets 'speaker_native.dart'), ($native -replace "`r`n", "`n") + "`n", $utf8)
Write-Host 'Written.'

# ---- 3. Use it on phones ----
Step '3/4 Pointing speaker.dart at it'
$speakerPath = Join-Path $widgets 'speaker.dart'
$speaker = [IO.File]::ReadAllText($speakerPath)
$before = "export 'speaker_stub.dart' if (dart.library.js_interop) 'speaker_web.dart';"
$after = "export 'speaker_stub.dart'`n    if (dart.library.js_interop) 'speaker_web.dart'`n    if (dart.library.io) 'speaker_native.dart';"
if ($speaker.Contains('speaker_native.dart')) {
    Write-Host 'Already done.'
} elseif ($speaker.Contains($before)) {
    [IO.File]::WriteAllText($speakerPath, $speaker.Replace($before, $after), $utf8)
    Write-Host 'Done.'
} else {
    Fail "speaker.dart does not have the export line this script expects. Change it by hand to:`n$after"
}

# ---- 4. Check ----
Step '4/4 Analyzing and testing'
Push-Location $mobile
try {
    flutter analyze
    if ($LASTEXITCODE -ne 0) { Fail 'The analyzer found problems. Send the output above.' }
    flutter test
    if ($LASTEXITCODE -ne 0) { Fail 'A test failed. Send the output above.' }
} finally { Pop-Location }

Write-Host "`nDone. Try it on a phone:" -ForegroundColor Green
Write-Host '  cd mobile'
Write-Host '  adb reverse tcp:5080 tcp:5080'
Write-Host '  flutter run'
Write-Host 'Open a question and tap the speaker button (להקריא).'
Write-Host 'If nothing is heard, the phone may have no Hebrew voice: Settings > System > Languages > Text-to-speech output.'
