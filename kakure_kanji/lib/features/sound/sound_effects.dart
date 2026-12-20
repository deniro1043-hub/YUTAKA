import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 効果音の種類（2026-12-15 ユーザーと決めた場面）。
///
/// 今の音（assets/sounds/*.wav）は tool/make_placeholder_sounds.py で作った仮の音。
/// 本番は効果音ラボ（https://soundeffect-lab.info/ 、クレジット不要・アプリ内の操作音として利用可、
/// 音ファイルの再配布は禁止）の音に差し替える。
enum Se {
  /// 画を選ぶ「ポン」
  select,

  /// 選択を外す「ポッ」
  deselect,

  /// 正解（部品を発見）「キラーン」
  correct,

  /// ちがう「ブブッ」
  wrong,

  /// もう見つけた部品「ポワン」
  already,

  /// 1文字クリアのファンファーレ
  clear,

  /// 図鑑に登録「シャキーン」
  register;

  String get asset => 'sounds/$name.wav';
}

/// 効果音と振動を鳴らす。失敗しても（音が出ない環境でも）ゲームは止めない。
class SoundEffects {
  SoundEffects({this.enabled = true});

  final bool enabled;
  final Map<Se, AudioPlayer> _players = {};

  Future<void> play(Se se) async {
    if (!enabled) return;
    try {
      final player = _players.putIfAbsent(se, () {
        final p = AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
        return p;
      });
      await player.stop();
      await player.play(AssetSource(se.asset));
    } catch (_) {
      // 音が出なくても続ける（テスト環境・一部のブラウザなど）
    }
  }

  /// 正解したときの軽い振動（iPhone のブラウザ版では振動しない）。
  Future<void> lightBuzz() async {
    if (!enabled) return;
    try {
      await HapticFeedback.lightImpact();
    } catch (_) {}
  }

  /// クリアしたときの少し強い振動。
  Future<void> clearBuzz() async {
    if (!enabled) return;
    try {
      await HapticFeedback.mediumImpact();
    } catch (_) {}
  }

  Future<void> dispose() async {
    for (final p in _players.values) {
      try {
        await p.dispose();
      } catch (_) {}
    }
  }
}

/// テストでは `SoundEffects(enabled: false)` に差し替える。
final soundEffectsProvider = Provider<SoundEffects>((ref) {
  final se = SoundEffects();
  ref.onDispose(se.dispose);
  return se;
});
