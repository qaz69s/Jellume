// FrostSearchField: the Frost 2 search input, plus accent match highlighting
// for result rows (spec §4, §5.4).
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import 'frost.dart';
import 'frost_pressable.dart';
import 'icons.dart';
import 'motion.dart';
import 'tokens.dart';

class FrostSearchField extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final bool autofocus;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onCleared;

  const FrostSearchField({
    super.key,
    this.controller,
    this.focusNode,
    this.hintText,
    this.autofocus = false,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.onCleared,
  });

  @override
  State<FrostSearchField> createState() => _FrostSearchFieldState();
}

class _FrostSearchFieldState extends State<FrostSearchField> {
  TextEditingController? _ownController;
  FocusNode? _ownFocus;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _focus.addListener(_changed);
  }

  @override
  void didUpdateWidget(FrostSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldController = oldWidget.controller ?? _ownController;
    if (!identical(oldController, _controller)) {
      oldController?.removeListener(_changed);
      _controller.addListener(_changed);
    }
    final oldFocus = oldWidget.focusNode ?? _ownFocus;
    if (!identical(oldFocus, _focus)) {
      oldFocus?.removeListener(_changed);
      _focus.addListener(_changed);
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _focus.removeListener(_changed);
    _ownController?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    widget.onCleared?.call();
    // Keep focus in the field after clearing (spec: return focus to trigger).
    if (_focus.canRequestFocus) _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    const height = FrostSizes.searchHeight;
    final radius = FrostRadii.capsule(height);
    final focused = _focus.hasFocus && widget.enabled;
    final hasText = _controller.text.isNotEmpty;
    final duration = FrostMotion.fade(context, FrostMotionKind.base);
    return Opacity(
      opacity: widget.enabled ? 1 : .38,
      child: AnimatedContainer(
        duration: duration,
        curve: FrostCurves.base,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: focused ? const [FrostFocus.inputGlow] : const [],
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: focused
              ? Border.all(color: FrostColors.accent, width: 1.5)
              : null,
        ),
        child: FrostSurface(
          tier: FrostTier.medium,
          radius: radius,
          padding: const EdgeInsets.only(left: FrostSpacing.md, right: 6),
          child: Row(
            children: [
              const FrostIcon(FrostGlyph.search),
              const SizedBox(width: FrostSpacing.sm),
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  autofocus: widget.autofocus,
                  enabled: widget.enabled,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  textInputAction: TextInputAction.search,
                  cursorColor: FrostColors.accent,
                  style: FrostType.bodyLarge.copyWith(
                    fontSize: 17,
                    color: FrostColors.textPrimary,
                  ),
                  decoration: InputDecoration.collapsed(
                    hintText: widget.hintText ?? context.tr('搜索'),
                    hintStyle: FrostType.bodyLarge.copyWith(
                      fontSize: 17,
                      color: FrostColors.textTertiary,
                    ),
                  ),
                ),
              ),
              if (hasText)
                FrostPressable(
                  onTap: widget.enabled ? _clear : null,
                  radius: FrostSizes.minTouch / 2,
                  semanticLabel: context.tr('清除'),
                  focusScale: false,
                  builder: (_, _) => const SizedBox.square(
                    dimension: FrostSizes.minTouch,
                    child: Center(
                      child: FrostIcon(
                        FrostGlyph.close,
                        color: FrostColors.textSecondary,
                      ),
                    ),
                  ),
                )
              else
                const SizedBox(width: 10),
            ],
          ),
        ),
      ),
    );
  }
}

/// Text with every case-insensitive occurrence of [query] in accent.
class FrostHighlightText extends StatelessWidget {
  final String text;
  final String query;
  final TextStyle? style;
  final int? maxLines;

  const FrostHighlightText(
    this.text, {
    super.key,
    required this.query,
    this.style,
    this.maxLines = 1,
  });

  static List<TextSpan> spans(String text, String query, TextStyle highlight) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return [TextSpan(text: text)];
    final haystack = text.toLowerCase();
    final spans = <TextSpan>[];
    var start = 0;
    while (true) {
      final index = haystack.indexOf(needle, start);
      if (index < 0) break;
      if (index > start) {
        spans.add(TextSpan(text: text.substring(start, index)));
      }
      spans.add(
        TextSpan(
          text: text.substring(index, index + needle.length),
          style: highlight,
        ),
      );
      start = index + needle.length;
    }
    if (start < text.length) spans.add(TextSpan(text: text.substring(start)));
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    return Text.rich(
      TextSpan(
        style: base,
        children: spans(
          text,
          query,
          const TextStyle(color: FrostColors.accent),
        ),
      ),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}
