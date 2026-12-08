import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/kente.dart';
import '../../core/max_width.dart';
import '../../state/party_provider.dart';
import 'create_tab.dart';
import 'play_tab.dart';
import 'teams_tab.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final party = context.watch<PartyProvider>();
    // Landscape cutouts and gesture bars live outside the safe zone; the
    // top bar insets its own content instead so its backdrop stays full-bleed.
    final insets = MediaQuery.paddingOf(context);
    return PopScope(
      canPop: party.activeTab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) party.switchTab(0);
      },
      child: Padding(
        padding: EdgeInsets.only(
          left: insets.left,
          right: insets.right,
          bottom: insets.bottom,
        ),
        child: Stack(
          children: [
            Column(
              children: [
                const _TopBar(),
                Expanded(
                  child: IndexedStack(
                    index: party.activeTab,
                    children: const [PlayTab(), TeamsTab(), CreateTab()],
                  ),
                ),
              ],
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: const MaxWidth(
                maxWidth: kContentMaxWidth,
                child: _BottomNav(),
              ),
            ),
            Positioned(
              top: insets.top + 8,
              left: 0,
              right: 0,
              child: const _ToastBanner(),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget implements PreferredSizeWidget {
  const _TopBar();

  @override
  Size get preferredSize => const Size.fromHeight(66);

  @override
  Widget build(BuildContext context) {
    final party = context.watch<PartyProvider>();
    final insets = MediaQuery.paddingOf(context);
    return Container(
      padding: EdgeInsets.fromLTRB(
        20 + insets.left,
        14 + insets.top,
        20 + insets.right,
        12,
      ),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.95),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
        ),
      ),
      child: MaxWidth(
        maxWidth: contentMaxWidth(context),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.kenteGold,
                    AppColors.coralRed,
                    AppColors.electricIndigo,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.kenteGold.withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: AppColors.obsidian,
                ),
                alignment: Alignment.center,
                child: const Text('🎭', style: TextStyle(fontSize: 17)),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RichText(
                      text: TextSpan(
                        style: AppTheme.display(20, FontWeight.w800),
                        children: const [
                          TextSpan(text: 'Chale '),
                          TextSpan(
                            text: 'Act!',
                            style: TextStyle(color: AppColors.kenteGold),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  const SizedBox(
                    width: 48,
                    child: KenteStrip(height: 3, opacity: 0.9),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: AppColors.kenteGold.withValues(alpha: 0.30),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🔥', style: TextStyle(fontSize: 12, height: 1)),
                  const SizedBox(width: 4),
                  Text(
                    '5',
                    style: AppTheme.display(
                      12,
                      FontWeight.w800,
                      color: AppColors.kenteGold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _RoundToggle(
              enabled: party.soundEnabled,
              onIcon: '🔊',
              offIcon: '🔇',
              tooltip: 'Sound effects',
              onTap: party.toggleSound,
            ),
            const SizedBox(width: 8),
            _RoundToggle(
              enabled: party.hapticsEnabled,
              onIcon: '📳',
              offIcon: '📴',
              tooltip: 'Vibration',
              onTap: party.toggleHaptics,
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundToggle extends StatelessWidget {
  const _RoundToggle({
    required this.enabled,
    required this.onIcon,
    required this.offIcon,
    required this.tooltip,
    required this.onTap,
  });

  final bool enabled;
  final String onIcon;
  final String offIcon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          ),
          alignment: Alignment.center,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: Text(
              enabled ? onIcon : offIcon,
              key: ValueKey((enabled, onIcon)),
              style: const TextStyle(fontSize: 15),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav();

  static const List<({String emoji, String label})> _items = [
    (emoji: '🎮', label: 'Play'),
    (emoji: '🏆', label: 'Teams'),
    (emoji: '✨', label: 'Create'),
  ];

  @override
  Widget build(BuildContext context) {
    final party = context.watch<PartyProvider>();
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          for (var i = 0; i < _items.length; i++)
            Expanded(
              child: _NavItem(
                item: _items[i],
                active: party.activeTab == i,
                onTap: () => party.switchTab(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.item,
    required this.active,
    required this.onTap,
  });

  final ({String emoji, String label}) item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active
              ? AppColors.electricIndigo.withValues(alpha: 0.20)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Text(item.emoji, style: const TextStyle(fontSize: 17, height: 1.1)),
            const SizedBox(height: 2),
            Text(
              item.label,
              style: AppTheme.body(
                11,
                FontWeight.w700,
                color: active ? AppColors.kenteGold : AppColors.slate400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToastBanner extends StatefulWidget {
  const _ToastBanner();

  @override
  State<_ToastBanner> createState() => _ToastBannerState();
}

class _ToastBannerState extends State<_ToastBanner> {
  Timer? _hideTimer;
  bool _visible = false;
  String _message = '';
  ToastController? _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller = context.read<ToastController>()..addListener(_onToast);
    });
  }

  void _onToast() {
    final controller = _controller;
    if (controller == null || !mounted) return;
    setState(() {
      _message = controller.message;
      _visible = true;
    });
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 2100), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _controller?.removeListener(_onToast);
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: _visible ? 1 : 0,
        duration: const Duration(milliseconds: 260),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.elevated,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black45,
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Text(_message, style: AppTheme.body(12, FontWeight.w700)),
          ),
        ),
      ),
    );
  }
}
