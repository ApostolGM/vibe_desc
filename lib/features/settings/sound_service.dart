import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:path/path.dart' as p;

enum Sfx { create, delete, status, linkMode, group }

class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  bool enabled = true;
  final Map<Sfx, AudioPlayer> _players = {};
  bool _prepared = false;

  Future<void> init() async {
    if (_prepared) return;
    final dir = Directory(p.join(Directory.current.path, 'data', 'sounds'));
    if (!dir.existsSync()) dir.createSync(recursive: true);

    final specs = <Sfx, _ToneSpec>{
      Sfx.create: _ToneSpec(660, 0.08, _Wave.sine),
      Sfx.delete: _ToneSpec(300, 0.12, _Wave.triangle),
      Sfx.status: _ToneSpec(880, 0.07, _Wave.sine),
      Sfx.linkMode: _ToneSpec(520, 0.09, _Wave.sine),
      Sfx.group: _ToneSpec(440, 0.10, _Wave.sine),
    };

    for (final e in specs.entries) {
      final file = File(p.join(dir.path, '${e.key.name}.wav'));
      if (!file.existsSync()) {
        file.writeAsBytesSync(_synthWav(e.value));
      }
      final player = AudioPlayer();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(0.35);
      _players[e.key] = player;
      await player.setSource(DeviceFileSource(file.path));
    }
    _prepared = true;
  }

  Future<void> play(Sfx sfx) async {
    if (!enabled) return;
    if (!_prepared) await init();
    final player = _players[sfx];
    if (player == null) return;
    try {
      await player.stop();
      await player.resume();
    } catch (_) {}
  }

  Future<void> dispose() async {
    for (final p in _players.values) {
      await p.dispose();
    }
    _players.clear();
    _prepared = false;
  }

  static Uint8List _synthWav(_ToneSpec spec) {
    const sampleRate = 22050;
    final n = (sampleRate * spec.duration).round();
    final samples = Int16List(n);
    final amp = 12000;
    for (var i = 0; i < n; i++) {
      final t = i / sampleRate;
      final phase = 2 * math.pi * spec.freq * t;
      double v;
      switch (spec.wave) {
        case _Wave.sine:
          v = math.sin(phase);
          break;
        case _Wave.triangle:
          v = (2 / math.pi) * math.asin(math.sin(phase));
          break;
      }
      final env = _envelope(i, n);
      samples[i] = (v * amp * env).round().clamp(-32768, 32767);
    }
    final dataSize = n * 2;
    final header = BytesBuilder();
    void str(String s) => header.add(s.codeUnits);
    void u32(int v) => header.add([
          v & 0xFF,
          (v >> 8) & 0xFF,
          (v >> 16) & 0xFF,
          (v >> 24) & 0xFF,
        ]);
    void u16(int v) => header.add([v & 0xFF, (v >> 8) & 0xFF]);

    str('RIFF');
    u32(36 + dataSize);
    str('WAVE');
    str('fmt ');
    u32(16);
    u16(1);
    u16(1);
    u32(sampleRate);
    u32(sampleRate * 2);
    u16(2);
    u16(16);
    str('data');
    u32(dataSize);
    final out = BytesBuilder();
    out.add(header.toBytes());
    final bd = ByteData(dataSize);
    for (var i = 0; i < n; i++) {
      bd.setInt16(i * 2, samples[i], Endian.little);
    }
    out.add(bd.buffer.asUint8List());
    return out.toBytes();
  }

  static double _envelope(int i, int n) {
    const attack = 0.1;
    const release = 0.4;
    final t = i / n;
    if (t < attack) return t / attack;
    if (t > 1 - release) return (1 - t) / release;
    return 1.0;
  }
}

class _ToneSpec {
  final double freq;
  final double duration;
  final _Wave wave;
  const _ToneSpec(this.freq, this.duration, this.wave);
}

enum _Wave { sine, triangle }