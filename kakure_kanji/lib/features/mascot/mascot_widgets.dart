import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../decor/patterns.dart';
import 'mascot.dart';

/// 亀の絵（画像がなければ何も描かない）。
class MascotImage extends StatelessWidget {
  const MascotImage({
    super.key,
    required this.gender,
    required this.stage,
    this.size = 160,
  });

  final Gender gender;
  final int stage;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    // 今の画像は背景が白いので、角を丸めてカードになじませる
    child: ClipRRect(
      borderRadius: BorderRadius.circular(size / 8),
      child: Image.asset(
        mascotImageAsset(gender, stage),
        key: ValueKey('mascot-$stage'),
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    ),
  );
}

/// ホームに出す亀のカード。押すとキャラクター画面へ。
class MascotCard extends ConsumerWidget {
  const MascotCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(mascotProvider);
    if (m == null || m.gender == null) return const SizedBox.shrink();
    return Card(
      key: const ValueKey('mascot-card'),
      child: InkWell(
        onTap: () => context.push('/mascot'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              MascotImage(gender: m.gender!, stage: m.stage, size: 96),
              const SizedBox(width: 12),
              Expanded(child: _StageText(state: m)),
            ],
          ),
        ),
      ),
    );
  }
}

class _StageText extends StatelessWidget {
  const _StageText({required this.state});

  final MascotState state;

  @override
  Widget build(BuildContext context) {
    final next = state.clearsToNext;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${stageFormLabel(state.stage)}（${state.gender!.label}）',
          style: const TextStyle(
            fontFamily: Taisho.mincho,
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: Taisho.ebicha,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'だんかい ${state.stage} / $kMascotStageCount ・ ${stageSeasonLabel(state.stage)}',
          key: const ValueKey('mascot-stage-label'),
        ),
        const SizedBox(height: 2),
        Text(
          next == null ? 'これで かんせい！' : 'あと $next 字 クリアで せいちょう',
          style: const TextStyle(fontSize: 13, color: Taisho.kon),
        ),
      ],
    );
  }
}

/// 初めてゲームを始めるときに、オス・メスを選ぶ画面（仕様 22.1）。
class MascotChooseScreen extends ConsumerWidget {
  const MascotChooseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> choose(Gender g) async {
      await ref.read(genderProvider.notifier).choose(g);
      if (context.mounted) context.pushReplacement('/grades');
    }

    return Scaffold(
      appBar: AppBar(title: const Text('かめを えらぶ')),
      body: AsanohaBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text(
                'いっしょに そだてる かめを えらんでね',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: Taisho.mincho,
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  color: Taisho.ebicha,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'かんじを クリアすると、たまごから すこしずつ せいちょうするよ',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  for (final g in const [Gender.male, Gender.female]) ...[
                    if (g == Gender.female) const SizedBox(width: 16),
                    Expanded(
                      child: Card(
                        key: ValueKey('choose-${g.name}'),
                        child: InkWell(
                          onTap: () => choose(g),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                MascotImage(gender: g, stage: 1, size: 110),
                                const SizedBox(height: 8),
                                Text(
                                  g.label,
                                  style: const TextStyle(
                                    fontFamily: Taisho.mincho,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 22,
                                    color: Taisho.ebicha,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (kMascotImages[Gender.male]!.isEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  '※ オスの えは じゅんびちゅう。いまは メスの えで ひょうじします',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// キャラクター画面（仕様 24.4 の一部：成長の確認）。
class MascotScreen extends ConsumerWidget {
  const MascotScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(mascotProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('キャラクター')),
      body: AsanohaBackground(
        child: m == null
            ? const Center(child: CircularProgressIndicator())
            : m.gender == null
            ? Center(
                child: FilledButton(
                  onPressed: () => context.push('/choose-mascot'),
                  child: const Text('かめを えらぶ'),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Center(
                    child: MascotImage(
                      gender: m.gender!,
                      stage: m.stage,
                      size: 240,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _StageText(state: m),
                  if (kTrialUsePlayableCount) ...[
                    const SizedBox(height: 16),
                    const Text(
                      '※ ためしの あいだは、いま あそべる字の かずを もとに せいちょうします',
                      style: TextStyle(fontSize: 13),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

/// クリア後に亀が成長したときに結果画面に出す部分。
class MascotGrowthBanner extends StatelessWidget {
  const MascotGrowthBanner({
    super.key,
    required this.gender,
    required this.stage,
  });

  final Gender gender;
  final int stage;

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('mascot-growth'),
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text(
        'かめが せいちょうした！',
        style: TextStyle(
          fontFamily: Taisho.mincho,
          fontWeight: FontWeight.w800,
          fontSize: 18,
          color: Taisho.kon,
        ),
      ),
      MascotImage(gender: gender, stage: stage, size: 120),
      Text(stageFormLabel(stage), style: const TextStyle(fontSize: 13)),
    ],
  );
}
