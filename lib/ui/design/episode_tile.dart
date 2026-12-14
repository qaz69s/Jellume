// EpisodeTile: horizontal episode row; the current episode gets a brighter
// rim, a finished one a full progress bar (spec §4, §5.2).
import 'package:flutter/widgets.dart';

import 'frost.dart';
import 'frost_artwork.dart';
import 'frost_pressable.dart';
import 'tokens.dart';

class EpisodeTile extends StatelessWidget {
  final ImageProvider? image;
  final String title;
  final String? meta;
  final String? overview;
  final double progress;
  final bool current;
  final bool watched;
  final VoidCallback? onTap;
  final FocusNode? focusNode;
  final bool autofocus;

  const EpisodeTile({
    super.key,
    required this.image,
    required this.title,
    this.meta,
    this.overview,
    this.progress = 0,
    this.current = false,
    this.watched = false,
    this.onTap,
    this.focusNode,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    final shown = watched ? 1.0 : progress;
    return FrostPressable(
      onTap: onTap,
      radius: FrostRadii.card,
      focusScale: false,
      focusNode: focusNode,
      autofocus: autofocus,
      selected: current,
      builder: (context, state) => Opacity(
        opacity: state.enabled ? 1 : .38,
        child: Stack(
          children: [
            FrostSurface(
              tier: FrostTier.light,
              radius: FrostRadii.card,
              mode: FrostMode.ambient,
              shadow: false,
              padding: const EdgeInsets.all(10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 132,
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          FrostRadii.thumbnail,
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            FrostArtwork(image: image),
                            if (shown > 0)
                              Positioned(
                                left: 8,
                                right: 8,
                                bottom: 6,
                                child: FrostProgressBar(
                                  value: shown,
                                  height: 3,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: FrostSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FrostType.bodyLarge.copyWith(
                            fontWeight: FontWeight.w600,
                            color: FrostColors.textPrimary,
                          ),
                        ),
                        if (meta != null)
                          Text(
                            meta!,
                            maxLines: 1,
                            style: FrostType.caption.copyWith(
                              color: FrostColors.textSecondary,
                            ),
                          ),
                        if (overview != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              overview!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: FrostType.caption.copyWith(
                                color: FrostColors.textTertiary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (current)
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(
                        Radius.circular(FrostRadii.card),
                      ),
                      border: Border.fromBorderSide(
                        BorderSide(color: Color(0x99FFFFFF), width: 1.5),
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
