// Artwork with an ambient-coloured placeholder and a 200 ms fade-in once
// decoded, so no white blocks flash (spec §6.4).
import 'package:flutter/widgets.dart';

import 'motion.dart';
import 'tokens.dart';

class FrostArtwork extends StatelessWidget {
  final ImageProvider? image;
  final BoxFit fit;
  final Alignment alignment;

  const FrostArtwork({
    super.key,
    required this.image,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
  });

  static const placeholder = ColoredBox(color: Color(0x14FFFFFF));

  @override
  Widget build(BuildContext context) {
    final image = this.image;
    if (image == null) return placeholder;
    final fade =
        FrostMotion.fade(context, FrostMotionKind.base) == Duration.zero
        ? Duration.zero
        : FrostDurations.imageFade;
    return Image(
      image: image,
      fit: fit,
      alignment: alignment,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => placeholder,
      frameBuilder: (context, child, frame, synchronous) {
        if (synchronous) return child;
        return Stack(
          fit: StackFit.passthrough,
          children: [
            placeholder,
            AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: fade,
              curve: Curves.easeOut,
              child: child,
            ),
          ],
        );
      },
    );
  }
}

/// Thin progress bar used by continue cards and episode tiles.
class FrostProgressBar extends StatelessWidget {
  final double value;
  final double height;
  const FrostProgressBar({super.key, required this.value, this.height = 4});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height / 2),
    child: SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0x40FFFFFF)),
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: value.clamp(0.0, 1.0),
            child: const ColoredBox(color: FrostColors.primaryFill),
          ),
        ],
      ),
    ),
  );
}
