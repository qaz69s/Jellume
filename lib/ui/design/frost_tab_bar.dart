// FrostTabBar: the floating capsule tab bar (spec §4, §3.5).
//
// 64 dp high, floating 24 dp above the bottom safe area. The selected item
// sits in an inset bright capsule that slides over 220 ms; dragging across
// the bar switches tabs.
import 'package:flutter/widgets.dart';

import 'frost.dart';
import 'frost_pressable.dart';
import 'icons.dart';
import 'motion.dart';
import 'tokens.dart';

class FrostTabItem {
  final FrostGlyph icon;
  final String label;
  const FrostTabItem({required this.icon, required this.label});
}

class FrostTabBar extends StatelessWidget {
  final List<FrostTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onChanged;
  final FrostMode mode;

  const FrostTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onChanged,
    this.mode = FrostMode.live,
  }) : assert(items.length > 0);

  /// Wraps [bar] at the bottom of a page: 24 dp above the safe area.
  static Widget floating(BuildContext context, Widget bar) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        FrostSpacing.pageInset,
        0,
        FrostSpacing.pageInset,
        FrostSizes.tabBarBottomGap + bottom,
      ),
      child: bar,
    );
  }

  void _dragTo(double dx, double width) {
    final index = (dx / (width / items.length)).floor().clamp(
      0,
      items.length - 1,
    );
    if (index != currentIndex) onChanged(index);
  }

  @override
  Widget build(BuildContext context) {
    const inset = 6.0;
    const radius = FrostSizes.tabBarHeight / 2;
    final duration = FrostMotion.movement(context, FrostMotionKind.base);
    return SizedBox(
      height: FrostSizes.tabBarHeight,
      child: FrostSurface(
        tier: FrostTier.light,
        radius: radius,
        mode: mode,
        padding: const EdgeInsets.all(inset),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final itemWidth = width / items.length;
            return GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragUpdate: (details) =>
                  _dragTo(details.localPosition.dx, width),
              child: Stack(
                children: [
                  AnimatedPositioned(
                    duration: duration,
                    curve: FrostCurves.base,
                    left: itemWidth * currentIndex.clamp(0, items.length - 1),
                    top: 0,
                    bottom: 0,
                    width: itemWidth,
                    child: const _SelectedCapsule(),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        Expanded(
                          child: _TabButton(
                            item: items[i],
                            selected: i == currentIndex,
                            onTap: () => onChanged(i),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SelectedCapsule extends StatelessWidget {
  const _SelectedCapsule();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(FrostSizes.tabBarHeight / 2),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0x40FFFFFF), Color(0x24FFFFFF), Color(0x33FFFFFF)],
      ),
      border: Border.all(color: const Color(0x38FFFFFF)),
    ),
  );
}

class _TabButton extends StatelessWidget {
  final FrostTabItem item;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? FrostColors.textPrimary
        : FrostColors.textSecondary;
    return FrostPressable(
      onTap: onTap,
      radius: FrostSizes.tabBarHeight / 2,
      selected: selected,
      focusScale: false,
      builder: (context, _) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FrostIcon(item.icon, color: color),
          const SizedBox(height: 2),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FrostType.micro.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
