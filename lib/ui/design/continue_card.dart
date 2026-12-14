// ContinueCard: 16:9 thumbnail, progress bar and a heavy small play key at
// the bottom right (spec §4).
import 'package:flutter/widgets.dart';

import 'frost.dart';
import 'frost_artwork.dart';
import 'frost_pressable.dart';
import 'icons.dart';
import 'tokens.dart';

class ContinueCard extends StatelessWidget {
  final ImageProvider? image;
  final String title;
  final String? subtitle;
  final double progress;
  final VoidCallback? onTap;
  final VoidCallback? onPlay;
  final String? playLabel;
  final double width;
  final FocusNode? focusNode;
  final ValueChanged<bool>? onFocusChange;

  const ContinueCard({
    super.key,
    required this.image,
    required this.title,
    required this.progress,
    this.subtitle,
    this.onTap,
    this.onPlay,
    this.playLabel,
    this.width = 248,
    this.focusNode,
    this.onFocusChange,
  });

  @override
  Widget build(BuildContext context) {
    final thumbnail = AspectRatio(
      aspectRatio: 16 / 9,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FrostRadii.thumbnail),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FrostArtwork(image: image),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0x8C000000)],
                  stops: [.5, 1],
                ),
              ),
            ),
            Positioned(
              left: 10,
              right: 54,
              bottom: 12,
              child: FrostProgressBar(value: progress),
            ),
          ],
        ),
      ),
    );
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              FrostPressable(
                onTap: onTap,
                radius: FrostRadii.thumbnail,
                focusNode: focusNode,
                onFocusChange: onFocusChange,
                semanticLabel: title,
                builder: (_, state) =>
                    Opacity(opacity: state.enabled ? 1 : .5, child: thumbnail),
              ),
              if (onPlay != null)
                Positioned(
                  right: 8,
                  bottom: 6,
                  child: FrostPressable(
                    onTap: onPlay,
                    radius: 18,
                    semanticLabel: playLabel ?? title,
                    builder: (_, _) => const SizedBox.square(
                      dimension: 36,
                      child: FrostSurface(
                        tier: FrostTier.heavy,
                        radius: 18,
                        mode: FrostMode.tint,
                        child: Center(
                          child: FrostIcon(FrostGlyph.play, size: 16),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: FrostSpacing.xs),
          ExcludeSemantics(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FrostType.bodyLarge.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: FrostColors.textPrimary,
              ),
            ),
          ),
          if (subtitle != null)
            ExcludeSemantics(
              child: Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FrostType.caption.copyWith(
                  color: FrostColors.textTertiary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
