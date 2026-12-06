import 'package:flutter/services.dart';

/// Plays custom Earshot sound effects (`open`, `tap`, `cardTap`, `toggle`,
/// `switch`, `success`) and triggers long badge-unlock phone vibration via the
/// native Android bridge while remaining safe in headless widget tests.
class SoundFx {
  SoundFx._();

  static const MethodChannel _channel =
      MethodChannel('com.skillora.skill_ora/native');

  static void open() => _play('open');

  static void tap() => _play('tap');

  static void cardTap() => _play('cardTap');

  static void toggle() => _play('toggle');

  static void switchTab() => _play('switch');

  static void success() => _play('success');

  static void vibrateLong() {
    _channel.invokeMethod<void>('vibrateLong').catchError((_) {
      HapticFeedback.heavyImpact();
    });
  }

  static void _play(String effect) {
    _channel.invokeMethod<void>('playSoundEffect', {'effect': effect}).catchError(
      (_) {},
    );
  }
}
