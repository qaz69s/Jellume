// PosterCard: 2:3 poster, rating badge top-left, watched check top-right,
// 1 dp inner rim (spec §4).
import 'package:flutter/widgets.dart';

import 'frost.dart';
import 'frost_artwork.dart';
import 'frost_pressable.dart';
import 'icons.dart';
import 'tokens.dart';

class PosterCard extends StatelessWidget {
  final ImageProvider? image;
  final String title;
  final String? subtitle;
  final String? rating;
  final bool watched;
  final VoidCallback? onTap;
  final Object? heroTag;
  final FocusNode? focusNode;
  final bool autofocus;
  final ValueChanged<bool>? onFocusChange;

  const PosterCard({
    super.key,
    required this.image,
    required this.title,
    this.subtitle,
    this.rating,
    this.watched = false,
    this.onTap,
    this.heroTag,
    this.focusNode,
    this.autofocus = false,
    this.onFocusChange,
  });

  @override
  Widget build(BuildContext context) {
    Widget artwork = FrostArtwork(image: image);
    if (heroTag != null) artwork = Hero(tag: heroTag!, child: artwork);
    final poster = AspectRatio(
      aspectRatio: 2 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FrostRadii.poster),
        child: Stack(
          fit: StackFit.expand,
          children: [
            artwork,
            if (rating != null)
              Positioned(left: 6, top: 6, child: _RatingBadge(rating: rating!)),
            if (watched)
              const Positioned(right: 6, top: 6, child: _WatchedMark()),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(
                    Radius.circular(FrostRadii.poster),
                  ),
                  border: Border.fromBorderSide(
                    BorderSide(color: Color(0x1FFFFFFF)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    final pressable = FrostPressable(
      onTap: onTap,
      radius: FrostRadii.poster,
      focusNode: focusNode,
      autofocus: autofocus,
      onFocusChange: onFocusChange,
      semanticLabel: title,
      builder: (_, state) =>
          Opacity(opacity: state.enabled ? 1 : .5, child: poster),
    );
    // In a fixed-height row (large text, small cells) the poster shrinks
    // instead of overflowing; in unbounded lists it keeps 2:3.
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (constraints.hasBoundedHeight)
            Flexible(child: pressable)
          else
            pressable,
          const SizedBox(height: FrostSpacing.xs),
          ExcludeSemantics(
            child: GestureDetector(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FrostType.bodyLarge.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: FrostColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FrostType.caption.copyWith(
                        color: FrostColors.textTertiary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingBadge extends StatelessWidget {
  final String rating;
  const _RatingBadge({required this.rating});

  @override
  Widget build(BuildContext context) => FrostSurface(
    tier: FrostTier.light,
    radius: 9,
    mode: FrostMode.tint,
    shadow: false,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0x40000000),
        borderRadius: BorderRadius.all(Radius.circular(9)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FrostIcon(
              FrostGlyph.star,
              size: 11,
              color: Color(0xFFFFD66B),
            ),
            const SizedBox(width: 3),
            Text(
              rating,
              style: FrostType.micro.copyWith(color: FrostColors.textPrimary),
            ),
          ],
        ),
      ),
    ),
  );
}

class _WatchedMark extends StatelessWidget {
  const _WatchedMark();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      color: FrostColors.primaryFill,
      shape: BoxShape.circle,
      boxShadow: [BoxShadow(color: Color(0x40000000), blurRadius: 4)],
    ),
    child: SizedBox.square(
      dimension: 22,
      child: Center(
        child: FrostIcon(
          FrostGlyph.check,
          size: 14,
          color: FrostColors.onPrimary,
        ),
      ),
    ),
  );
}
