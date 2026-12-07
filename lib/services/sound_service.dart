import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

enum GameSound { tap, countdown, go, correct, pass, tick, finish }

/// Zero-asset synthesizer: reproduces the prototype's Web Audio notes as
/// 16-bit PCM WAV buffers generated at runtime.
///
/// The player is configured for **game/sonification** audio so Android does
/// not attach it to the media surface — that attachment is what kills the
/// whole app on some Samsung devices when the surface is recreated during
/// rotation (MEDIA_ERROR_SERVER_DIED). Errors are caught and the player is
/// recreated so a single codec failure never takes down the game.
class SoundService {
  SoundService();

  static const int _sampleRate = 44100;

  bool enabled = true;

  final Map<GameSound, Uint8List> _cache = {};
  AudioPlayer? _player;

  /// Called on app lifecycle changes to stop audio and release the player
  /// before the OS destroys the surface (rotation, backgrounding).
  void releasePlayer() {
    try {
      _player?.stop();
      _player?.dispose();
    } catch (_) {}
    _player = null;
  }

  AudioPlayer _ensurePlayer() {
    final existing = _player;
    if (existing != null) return existing;
    // AudioPlayer() triggers an async platform call that throws
    // MissingPluginException in tests. Suppress it at the zone level.
    AudioPlayer? player;
    runZonedGuarded(() {
      player = AudioPlayer();
    }, (error, stack) {});
    // Tell Android this is a game sound, not media — avoids surface coupling.
    player!
        .setAudioContext(
          AudioContext(
            android: AudioContextAndroid(
              contentType: AndroidContentType.sonification,
              usageType: AndroidUsageType.game,
              audioFocus: AndroidAudioFocus.none,
            ),
            iOS: AudioContextIOS(
              category: AVAudioSessionCategory.playback,
              options: {AVAudioSessionOptions.mixWithOthers},
            ),
          ),
        )
        .catchError((_) {});
    player!.setReleaseMode(ReleaseMode.stop).catchError((_) {});
    player!.onPlayerComplete.listen((_) {}).onError((_) {
      releasePlayer();
    });
    _player = player;
    return player!;
  }

  Future<void> play(GameSound sound) async {
    if (!enabled) return;
    try {
      final bytes = _cache.putIfAbsent(sound, () => _synthesize(sound));
      final player = _ensurePlayer();
      await player.stop();
      await player.play(BytesSource(bytes));
    } catch (_) {
      // On any failure, release and let the next play rebuild.
      releasePlayer();
    }
  }

  void dispose() {
    releasePlayer();
    _cache.clear();
  }

  Uint8List _synthesize(GameSound sound) {
    final track = _Track();
    switch (sound) {
      case GameSound.tap:
        track.exponentialFreq(
          wave: _Wave.sine,
          freqStart: 520,
          freqEnd: 320,
          start: 0,
          duration: 0.065,
          gain: 0.12,
          gainDur: 0.06,
        );
      case GameSound.countdown:
        track.constant(
          wave: _Wave.triangle,
          freq: 440,
          start: 0,
          duration: 0.2,
          gain: 0.2,
          gainDur: 0.18,
        );
      case GameSound.go:
        const notes = [523.25, 659.25, 783.99, 1046.5];
        for (var i = 0; i < notes.length; i++) {
          track.constant(
            wave: _Wave.triangle,
            freq: notes[i],
            start: i * 0.055,
            duration: 0.26,
            gain: 0.18,
            gainDur: 0.25,
          );
        }
      case GameSound.correct:
        const notes = [587.33, 880.0];
        for (var i = 0; i < notes.length; i++) {
          track.constant(
            wave: _Wave.sine,
            freq: notes[i],
            start: i * 0.06,
            duration: 0.3,
            gain: 0.24,
            gainDur: 0.28,
          );
        }
      case GameSound.pass:
        track.exponentialFreq(
          wave: _Wave.sawtooth,
          freqStart: 280,
          freqEnd: 140,
          start: 0,
          duration: 0.19,
          gain: 0.11,
          gainDur: 0.18,
        );
      case GameSound.tick:
        track.constant(
          wave: _Wave.square,
          freq: 880,
          start: 0,
          duration: 0.05,
          gain: 0.06,
          gainDur: 0.045,
        );
      case GameSound.finish:
        const notes = [523.25, 659.25, 783.99, 1046.5];
        for (var i = 0; i < notes.length; i++) {
          track.constant(
            wave: _Wave.triangle,
            freq: notes[i],
            start: i * 0.09,
            duration: 0.46,
            gain: 0.2,
            gainDur: 0.45,
          );
        }
    }
    return track.toWav();
  }
}

enum _Wave { sine, triangle, sawtooth, square }

class _Track {
  final List<double> _samples = [];

  void _ensureLength(int length) {
    while (_samples.length < length) {
      _samples.add(0);
    }
  }

  void constant({
    required _Wave wave,
    required double freq,
    required double start,
    required double duration,
    required double gain,
    required double gainDur,
  }) {
    _render(
      wave: wave,
      start: start,
      duration: duration,
      gain: gain,
      gainDur: gainDur,
      freqAt: (_) => freq,
    );
  }

  void exponentialFreq({
    required _Wave wave,
    required double freqStart,
    required double freqEnd,
    required double start,
    required double duration,
    required double gain,
    required double gainDur,
  }) {
    final t0 = start * SoundService._sampleRate;
    final rampSamples = gainDur * SoundService._sampleRate;
    final ratio = freqEnd / freqStart;
    _render(
      wave: wave,
      start: start,
      duration: duration,
      gain: gain,
      gainDur: gainDur,
      freqAt: (int n) {
        final local = (n - t0) / rampSamples.clamp(1, double.infinity);
        return freqStart * math.pow(ratio, local.clamp(0.0, 1.0)).toDouble();
      },
    );
  }

  void _render({
    required _Wave wave,
    required double start,
    required double duration,
    required double gain,
    required double gainDur,
    required double Function(int n) freqAt,
  }) {
    final rate = SoundService._sampleRate;
    final startSample = (start * rate).round();
    final endSample = ((start + duration) * rate).round();
    final rampSamples = (gainDur * rate).round().clamp(1, 1 << 30);
    _ensureLength(endSample);
    var phase = 0.0;
    for (var n = startSample; n < endSample; n++) {
      final elapsed = n - startSample;
      final freq = freqAt(n);
      phase += 2 * math.pi * freq / rate;
      final envelope = gain * math.pow(0.001 / gain, elapsed / rampSamples);
      _samples[n] += _oscillate(wave, phase) * envelope;
    }
  }

  static double _oscillate(_Wave wave, double phase) {
    final t = phase % (2 * math.pi);
    switch (wave) {
      case _Wave.sine:
        return math.sin(phase);
      case _Wave.triangle:
        final u = t / (2 * math.pi);
        return 4 * (u - (u + 0.5).floor()) - 1;
      case _Wave.sawtooth:
        return 2 * (t / (2 * math.pi)) - 1;
      case _Wave.square:
        return t < math.pi ? 1 : -1;
    }
  }

  Uint8List toWav() {
    final sampleCount = _samples.length;
    final bytes = Uint8List(44 + sampleCount * 2);
    final data = ByteData.view(bytes.buffer);
    void writeTag(int offset, String tag) {
      for (var i = 0; i < 4; i++) {
        bytes[offset + i] = tag.codeUnitAt(i);
      }
    }

    writeTag(0, 'RIFF');
    data.setUint32(4, 36 + sampleCount * 2, Endian.little);
    writeTag(8, 'WAVE');
    writeTag(12, 'fmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little);
    data.setUint16(22, 1, Endian.little);
    data.setUint32(24, SoundService._sampleRate, Endian.little);
    data.setUint32(28, SoundService._sampleRate * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    writeTag(36, 'data');
    data.setUint32(40, sampleCount * 2, Endian.little);
    for (var i = 0; i < sampleCount; i++) {
      final clamped = _samples[i].clamp(-1.0, 1.0);
      data.setInt16(44 + i * 2, (clamped * 32767).round(), Endian.little);
    }
    return bytes;
  }
}
