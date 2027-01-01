import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum GameEffect { tap, letter, land, open, back, correct, wrong, over }

/// Plays the sounds and the background music of the game. The files are made by
/// tool/make_sounds.py. Sound is never essential: if the player cannot start,
/// the game goes on silently.
class GameSound {
  GameSound._();

  static final GameSound instance = GameSound._();

  static const String _key = "sound";
  static const String _musicKey = "music";

  /// Kept well under the effects, so it stays in the background.
  static const double _musicVolume = .35;

  /// Steps of a major scale, in semitones. Right answers in a row climb it.
  static const List<int> _scale = [0, 2, 4, 5, 7, 9, 11, 12];

  final ValueNotifier<bool> isOn = ValueNotifier(true);
  final ValueNotifier<bool> isMusicOn = ValueNotifier(true);
  final Map<GameEffect, AudioSource> _sources = {};

  SharedPreferences? _preferences;
  AppLifecycleListener? _lifecycle;
  Future<void> _work = Future.value();
  AudioSource? _music;
  bool _isVisible = true;
  int _streak = 0;

  /// Called when an effect is asked for, even while nothing can be heard.
  @visibleForTesting
  void Function(GameEffect effect)? onPlay;

  Future<void> start(SharedPreferences preferences) {
    _preferences = preferences;
    isOn.value = preferences.getBool(_key) ?? true;
    isMusicOn.value = preferences.getBool(_musicKey) ?? true;
    // Goes quiet and lets go of the audio device while the player is in
    // another app or the phone is locked.
    _lifecycle ??= AppLifecycleListener(
      onPause: () => _setVisible(false),
      onResume: () => _setVisible(true),
    );
    return _update();
  }

  Future<void> setOn(bool value) async {
    isOn.value = value;
    await _preferences?.setBool(_key, value);
    await _update();
    if (value) play(GameEffect.correct);
  }

  Future<void> setMusicOn(bool value) async {
    isMusicOn.value = value;
    await _preferences?.setBool(_musicKey, value);
    await _update();
  }

  void _setVisible(bool value) {
    _isVisible = value;
    _update();
  }

  /// Brings the audio engine and the music in line with the settings. Updates
  /// wait for each other, so quick changes cannot overlap.
  Future<void> _update() => _work = _work.then((_) async {
        try {
          final isNeeded = _isVisible && (isOn.value || isMusicOn.value);
          if (!isNeeded) {
            if (_sources.isEmpty) return;
            _sources.clear();
            _music = null;
            await SoLoud.instance.deinitAsync();
            return;
          }
          if (_sources.isEmpty) await _load();
          await _updateMusic();
        } catch (e) {
          _sources.clear();
          _music = null;
          debugPrint("Sound is not available: $e");
        }
      });

  Future<void> _load() async {
    if (!SoLoud.instance.isInitialized) {
      await SoLoud.instance.init(channels: Channels.mono, bufferSize: 1024);
    }
    for (final effect in GameEffect.values) {
      _sources[effect] =
          await SoLoud.instance.loadAsset("assets/sounds/${effect.name}.wav");
    }
  }

  Future<void> _updateMusic() async {
    final music = _music;
    if (isMusicOn.value && music == null) {
      final source = await SoLoud.instance.loadAsset("assets/sounds/music.wav");
      final handle = SoLoud.instance.play(source, volume: 0, looping: true);
      // Many quick effects at once must never push the music out.
      SoLoud.instance.setProtectVoice(handle, true);
      SoLoud.instance
          .fadeVolume(handle, _musicVolume, const Duration(seconds: 1));
      _music = source;
    } else if (!isMusicOn.value && music != null) {
      _music = null;
      await SoLoud.instance.disposeSource(music);
    }
  }

  /// Plays [effect], raised by [semitones].
  void play(GameEffect effect, {int semitones = 0}) {
    onPlay?.call(effect);
    final source = _sources[effect];
    if (source == null || !isOn.value) return;
    try {
      final handle = SoLoud.instance.play(source);
      if (semitones != 0) {
        SoLoud.instance
            .setRelativePlaySpeed(handle, pow(2, semitones / 12).toDouble());
      }
    } catch (e) {
      debugPrint("Sound could not be played: $e");
    }
  }

  /// A letter of the logo: each one has its own note.
  void letter(int index) =>
      play(GameEffect.letter, semitones: _scale[index % _scale.length]);

  void correct() {
    play(GameEffect.correct, semitones: _scale[min(_streak, 7)]);
    _streak++;
  }

  void wrong() {
    _streak = 0;
    play(GameEffect.wrong);
  }

  void over() {
    _streak = 0;
    play(GameEffect.over);
  }
}
