// HeroCarousel: the home page's large card carousel (spec §4, §5.1).
//
// Radius 30, background art with a 62 % bottom fade, quality badges, title,
// metadata, the primary action, add and info keys, and a page capsule.
// Auto-advances every 6 s (paused while dragging or while a key inside has
// focus); [onPageChanged] lets the page switch the ambient backdrop.
import 'dart:async';

import 'package:flutter/widgets.dart';

import 'frost.dart';
import 'frost_artwork.dart';
import 'frost_button.dart';
import 'frost_chip.dart';
import 'icons.dart';
import 'motion.dart';
import 'tokens.dart';

class HeroCarouselItem {
  final String id;
  final ImageProvider? image;
  final String title;
  final String? meta;
  final List<String> badges;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final VoidCallback? onAdd;
  final VoidCallback? onInfo;

  const HeroCarouselItem({
    required this.id,
    required this.image,
    required this.title,
    required this.primaryLabel,
    this.meta,
    this.badges = const [],
    this.onPrimary,
    this.onAdd,
    this.onInfo,
  });
}

class HeroCarousel extends StatefulWidget {
  final List<HeroCarouselItem> items;
  final ValueChanged<int>? onPageChanged;
  final bool autoplay;
  final double height;
  final String addLabel;
  final String infoLabel;

  const HeroCarousel({
    super.key,
    required this.items,
    required this.addLabel,
    required this.infoLabel,
    this.onPageChanged,
    this.autoplay = true,
    this.height = 460,
  });

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> {
  final _controller = PageController();
  Timer? _timer;
  int _page = 0;
  bool _dragging = false, _focusInside = false;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(HeroCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_page >= widget.items.length) _page = 0;
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = null;
    if (!widget.autoplay || widget.items.length < 2) return;
    if (_dragging || _focusInside) return;
    _timer = Timer(FrostDurations.carouselInterval, _advance);
  }

  void _advance() {
    if (!mounted || !_controller.hasClients) return;
    final next = (_page + 1) % widget.items.length;
    final duration = FrostMotion.movement(context, FrostMotionKind.slow);
    if (duration == Duration.zero || next == 0) {
      _controller.jumpToPage(next);
    } else {
      _controller.animateToPage(
        next,
        duration: duration,
        curve: FrostCurves.slow,
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return SizedBox(height: widget.height);
    return SizedBox(
      height: widget.height,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (value) {
          _focusInside = value;
          _schedule();
        },
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification is ScrollStartNotification &&
                notification.dragDetails != null) {
              _dragging = true;
              _schedule();
            } else if (notification is ScrollEndNotification) {
              _dragging = false;
              _schedule();
            }
            return false;
          },
          child: Stack(
            children: [
              PageView.builder(
                controller: _controller,
                itemCount: widget.items.length,
                onPageChanged: (index) {
                  setState(() => _page = index);
                  widget.onPageChanged?.call(index);
                  _schedule();
                },
                itemBuilder: (context, index) => _HeroPage(
                  item: widget.items[index],
                  addLabel: widget.addLabel,
                  infoLabel: widget.infoLabel,
                ),
              ),
              if (widget.items.length > 1)
                Positioned(
                  right: FrostSpacing.pageInset + FrostSpacing.md,
                  top: FrostSpacing.md,
                  child: _PageCapsule(count: widget.items.length, page: _page),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroPage extends StatelessWidget {
  final HeroCarouselItem item;
  final String addLabel, infoLabel;
  const _HeroPage({
    required this.item,
    required this.addLabel,
    required this.infoLabel,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: FrostSpacing.pageInset),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(FrostRadii.carousel),
      child: Stack(
        fit: StackFit.expand,
        children: [
          FrostArtwork(image: item.image),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x0005080F), Color(0xD905080F)],
                stops: [.38, 1],
              ),
            ),
          ),
          Positioned(
            left: FrostSpacing.lg,
            right: FrostSpacing.lg,
            bottom: FrostSpacing.lg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.badges.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final badge in item.badges)
                        FrostChip.tag(label: badge),
                    ],
                  ),
                const SizedBox(height: FrostSpacing.xs),
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: FrostType.h1.copyWith(color: FrostColors.textPrimary),
                ),
                if (item.meta != null)
                  Padding(
                    padding: const EdgeInsets.only(top: FrostSpacing.xxs),
                    child: Text(
                      item.meta!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FrostType.caption.copyWith(
                        color: FrostColors.textSecondary,
                      ),
                    ),
                  ),
                const SizedBox(height: FrostSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: FrostButton.primary(
                        label: item.primaryLabel,
                        icon: FrostGlyph.play,
                        expand: true,
                        onPressed: item.onPrimary,
                      ),
                    ),
                    const SizedBox(width: FrostSpacing.sm),
                    FrostButton.circle(
                      icon: FrostGlyph.plus,
                      semanticLabel: addLabel,
                      size: FrostSizes.primaryHeight,
                      mode: FrostMode.tint,
                      onPressed: item.onAdd,
                    ),
                    const SizedBox(width: FrostSpacing.sm),
                    FrostButton.circle(
                      icon: FrostGlyph.info,
                      semanticLabel: infoLabel,
                      size: FrostSizes.primaryHeight,
                      mode: FrostMode.tint,
                      onPressed: item.onInfo,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _PageCapsule extends StatelessWidget {
  final int count, page;
  const _PageCapsule({required this.count, required this.page});

  @override
  Widget build(BuildContext context) {
    final duration = FrostMotion.movement(context, FrostMotionKind.base);
    return FrostSurface(
      tier: FrostTier.light,
      radius: 10,
      mode: FrostMode.tint,
      shadow: false,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: duration,
              curve: FrostCurves.base,
              margin: EdgeInsets.only(left: i == 0 ? 0 : 4),
              width: i == page ? 16 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == page
                    ? FrostColors.primaryFill
                    : const Color(0x66FFFFFF),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
        ],
      ),
    );
  }
}
