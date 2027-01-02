import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../decor/patterns.dart';
import '../mascot/mascot.dart';
import '../mascot/mascot_widgets.dart';

/// ホーム画面（仕様 24.1）。
///
/// メダル・設定は Phase5 以降で作るので、今は「じゅんびちゅう」。
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('かくれ漢字'),
        actions: [
          IconButton(
            tooltip: 'ライセンス',
            icon: const Icon(Icons.info_outline),
            onPressed: () =>
                showLicensePage(context: context, applicationName: 'かくれ漢字'),
          ),
        ],
      ),
      body: AsanohaBackground(
        child: Column(
          children: [
            const YagasuriBand(),
            Expanded(
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        const _Title(),
                        const SizedBox(height: 20),
                        const MascotCard(),
                        const SizedBox(height: 12),
                        _MenuButton(
                          key: const ValueKey('menu-start'),
                          icon: Icons.play_arrow_rounded,
                          label: 'スタート',
                          primary: true,
                          // 初めてのときは、先にオス・メスを選ぶ（仕様 22.1）
                          onPressed: () async {
                            final gender = await ref.read(
                              genderProvider.future,
                            );
                            if (!context.mounted) return;
                            context.push(
                              gender == null ? '/choose-mascot' : '/grades',
                            );
                          },
                        ),
                        _MenuButton(
                          key: const ValueKey('menu-dictionary'),
                          icon: Icons.menu_book_rounded,
                          label: 'ずかん',
                          onPressed: () => context.push('/dictionary'),
                        ),
                        const _MenuButton(
                          icon: Icons.military_tech_rounded,
                          label: 'メダル（じゅんびちゅう）',
                        ),
                        _MenuButton(
                          key: const ValueKey('menu-mascot'),
                          icon: Icons.pets_rounded,
                          label: 'キャラクター',
                          onPressed: () => context.push('/mascot'),
                        ),
                        const _MenuButton(
                          icon: Icons.settings_rounded,
                          label: 'せってい（じゅんびちゅう）',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// タイトル（明朝体の大きな題字と、金の飾り線）。
class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      Text(
        'かくれ漢字',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: Taisho.mincho,
          fontWeight: FontWeight.w800,
          fontSize: 44,
          height: 1.1,
          color: Taisho.ebicha,
          letterSpacing: 6,
        ),
      ),
      SizedBox(height: 10),
      _Ornament(),
      SizedBox(height: 8),
      Text(
        '漢字の中に かくれた 漢字を さがそう',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 15, color: Taisho.kon),
      ),
    ],
  );
}

/// 金の飾り線（◆を中央に置いた細い線）。
class _Ornament extends StatelessWidget {
  const _Ornament();

  @override
  Widget build(BuildContext context) => const Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      SizedBox(width: 70, child: Divider(color: Taisho.kin, thickness: 2)),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 8),
        child: Icon(Icons.diamond, size: 14, color: Taisho.kin),
      ),
      SizedBox(width: 70, child: Divider(color: Taisho.kin, thickness: 2)),
    ],
  );
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(64)),
      textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 20)),
      alignment: Alignment.centerLeft,
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 24),
      ),
    );
    final child = Row(
      children: [
        Icon(icon),
        const SizedBox(width: 16),
        // 画面が狭いときは折り返す（はみ出さない）
        Expanded(child: Text(label, softWrap: true)),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: primary
          ? FilledButton(onPressed: onPressed, style: style, child: child)
          : OutlinedButton(onPressed: onPressed, style: style, child: child),
    );
  }
}
