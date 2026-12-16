// Component gallery for the frost design language.
//
// Reachable from Settings › About in every build while the UI refactor is
// being reviewed on devices; compile with
// `--dart-define=JELLUME_DESIGN_DEMO=false` to hide it. Uses synthetic
// artwork only.
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import 'ambient.dart';
import 'continue_card.dart';
import 'episode_tile.dart';
import 'frost.dart';
import 'frost_button.dart';
import 'frost_chip.dart';
import 'frost_list.dart';
import 'frost_search.dart';
import 'frost_segmented.dart';
import 'frost_sheet.dart';
import 'frost_tab_bar.dart';
import 'hero_carousel.dart';
import 'icons.dart';
import 'poster_card.dart';
import 'tokens.dart';

/// Whether the gallery entry is offered in Settings.
const frostDemoAvailable = bool.fromEnvironment(
  'JELLUME_DESIGN_DEMO',
  defaultValue: true,
);

class FrostComponentDemoPage extends StatefulWidget {
  /// Synthetic posters; generated when null. Tests pass their own.
  final List<ImageProvider>? posters;
  final bool autoplay;

  const FrostComponentDemoPage({super.key, this.posters, this.autoplay = true});

  @override
  State<FrostComponentDemoPage> createState() => _FrostComponentDemoPageState();
}

class _FrostComponentDemoPageState extends State<FrostComponentDemoPage> {
  static const _palettes = [
    [Color(0xFF5B2A86), Color(0xFF1B3A8C), Color(0xFFE07BB5)],
    [Color(0xFF1F6B4A), Color(0xFF7DBE5A), Color(0xFFF2D27A)],
    [Color(0xFF8A3B12), Color(0xFFE48A3C), Color(0xFF2C1A3F)],
    [Color(0xFF173B5C), Color(0xFF5FA8D3), Color(0xFFE3F2FD)],
  ];

  List<ImageProvider>? _posters;
  int _ambient = 0, _tab = 0, _segment = 1, _chip = 0;
  bool _skipIntro = true;

  @override
  void initState() {
    super.initState();
    _posters = widget.posters;
    if (_posters == null) unawaited(_generate());
  }

  Future<void> _generate() async {
    final posters = <ImageProvider>[];
    for (final colors in _palettes) {
      posters.add(MemoryImage(await _poster(colors)));
    }
    if (mounted) setState(() => _posters = posters);
  }

  static Future<Uint8List> _poster(List<Color> colors) async {
    const size = Size(200, 300);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(rect),
    );
    canvas.drawCircle(
      const Offset(140, 90),
      52,
      Paint()..color = colors.last.withValues(alpha: .7),
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(200, 300);
    picture.dispose();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return bytes!.buffer.asUint8List();
  }

  ImageProvider? _artwork(int i) {
    final posters = _posters;
    if (posters == null || posters.isEmpty) return null;
    return posters[i % posters.length];
  }

  String _sample(int i) => context.tr('示例影片 {0}', [i + 1]);

  Widget _section(String title, Widget child) => Padding(
    padding: const EdgeInsets.only(top: FrostSpacing.xxl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: FrostType.h2.copyWith(color: FrostColors.textPrimary),
          ),
        ),
        const SizedBox(height: FrostSpacing.sm),
        child,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final inset = FrostSpacing.pageInset;
    final tabs = [
      FrostTabItem(icon: FrostGlyph.home, label: context.tr('首页')),
      FrostTabItem(icon: FrostGlyph.library, label: context.tr('媒体库')),
      FrostTabItem(icon: FrostGlyph.search, label: context.tr('搜索')),
      FrostTabItem(icon: FrostGlyph.profile, label: context.tr('我的')),
    ];
    final list = ListView(
      padding: EdgeInsets.fromLTRB(
        inset,
        MediaQuery.paddingOf(context).top + FrostSpacing.sm,
        inset,
        FrostSizes.tabBarHeight + FrostSizes.tabBarBottomGap + 48,
      ),
      children: [
        Row(
          children: [
            FrostButton.circle(
              icon: FrostGlyph.back,
              semanticLabel: context.tr('返回'),
              size: FrostSizes.minTouch,
              onPressed: () => Navigator.maybePop(context),
            ),
            const SizedBox(width: FrostSpacing.sm),
            Expanded(
              child: Text(
                context.tr('组件演示'),
                style: FrostType.h1.copyWith(color: FrostColors.textPrimary),
              ),
            ),
          ],
        ),
        _section(
          context.tr('切换氛围背景'),
          FrostSegmented<int>(
            segments: [
              for (var i = 0; i < _palettes.length; i++)
                FrostSegment(value: i, label: '${i + 1}'),
            ],
            selected: _ambient,
            onChanged: (value) => setState(() => _ambient = value),
          ),
        ),
        _section(
          context.tr('雾玻璃材质'),
          FrostBackdropGroup(
            child: Row(
              children: [
                for (final (tier, label) in [
                  (FrostTier.light, '轻'),
                  (FrostTier.medium, '中'),
                  (FrostTier.heavy, '重'),
                ]) ...[
                  Expanded(
                    child: SizedBox(
                      height: 84,
                      child: FrostSurface(
                        tier: tier,
                        child: Center(
                          child: Text(
                            context.tr(label),
                            style: FrostType.bodyLarge,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (tier != FrostTier.heavy)
                    const SizedBox(width: FrostSpacing.sm),
                ],
              ],
            ),
          ),
        ),
        _section(
          context.tr('按钮'),
          Wrap(
            spacing: FrostSpacing.sm,
            runSpacing: FrostSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FrostButton.primary(
                label: context.tr('播放'),
                icon: FrostGlyph.play,
                onPressed: () {},
              ),
              FrostButton.pill(
                label: context.tr('快速连接'),
                icon: FrostGlyph.qrCode,
                mode: FrostMode.ambient,
                onPressed: () {},
              ),
              FrostButton.circle(
                icon: FrostGlyph.heart,
                semanticLabel: context.tr('收藏'),
                mode: FrostMode.ambient,
                onPressed: () {},
              ),
              FrostButton.circle(
                icon: FrostGlyph.pause,
                semanticLabel: context.tr('暂停'),
                tier: FrostTier.heavy,
                mode: FrostMode.ambient,
                size: 56,
                onPressed: () {},
              ),
              FrostButton.pill(
                label: context.tr('不可用'),
                mode: FrostMode.ambient,
                onPressed: null,
              ),
            ],
          ),
        ),
        _section(
          context.tr('分段与芯片'),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FrostSegmented<int>(
                segments: [
                  for (final (i, label) in [(0, '电影'), (1, '剧集'), (2, '动漫')])
                    FrostSegment(value: i, label: context.tr(label)),
                ],
                selected: _segment,
                onChanged: (value) => setState(() => _segment = value),
              ),
              const SizedBox(height: FrostSpacing.sm),
              Wrap(
                spacing: FrostSpacing.xs,
                runSpacing: FrostSpacing.xs,
                children: [
                  for (final (i, label) in [(0, '全部'), (1, '未看'), (2, '收藏')])
                    FrostChip(
                      label: context.tr(label),
                      count: i == 0 ? 128 : null,
                      selected: _chip == i,
                      onTap: () => setState(() => _chip = i),
                    ),
                  const FrostChip.tag(label: '4K'),
                  const FrostChip.tag(label: 'HDR10'),
                ],
              ),
            ],
          ),
        ),
        _section(
          context.tr('搜索'),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FrostSearchField(),
              const SizedBox(height: FrostSpacing.sm),
              FrostHighlightText(
                _sample(0),
                query: context.tr('示例'),
                style: FrostType.bodyLarge.copyWith(
                  color: FrostColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        _section(
          context.tr('列表'),
          FrostListGroup(
            header: context.tr('播放'),
            children: [
              FrostListItem(
                icon: FrostGlyph.speed,
                title: context.tr('默认画质'),
                value: context.tr('原画'),
                onTap: () {},
              ),
              FrostListItem.toggle(
                icon: FrostGlyph.forward,
                iconBackground: const Color(0xFF3F8F6B),
                title: context.tr('自动跳过片头片尾'),
                toggled: _skipIntro,
                onToggle: (value) => setState(() => _skipIntro = value),
              ),
              FrostListItem(
                icon: FrostGlyph.subtitles,
                iconBackground: const Color(0xFF7A55B5),
                title: context.tr('字幕'),
                onTap: () => showFrostSheet<void>(
                  context,
                  title: context.tr('字幕'),
                  builder: (context) => FrostListGroup(
                    children: [
                      FrostListItem(title: context.tr('关闭'), onTap: () {}),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        _section(
          context.tr('媒体卡片'),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HeroCarousel(
                height: 380,
                autoplay: widget.autoplay,
                addLabel: context.tr('加入收藏'),
                infoLabel: context.tr('更多信息'),
                onPageChanged: (index) =>
                    setState(() => _ambient = index % _palettes.length),
                items: [
                  for (var i = 0; i < 3; i++)
                    HeroCarouselItem(
                      id: 'demo-$i',
                      image: _artwork(i),
                      title: _sample(i),
                      meta: '2026 · 2 · ★ 9.2',
                      badges: const ['4K', 'HDR10'],
                      primaryLabel: context.tr('继续 S{0}·E{1}', [1, 3]),
                      onPrimary: () {},
                      onAdd: () {},
                      onInfo: () {},
                    ),
                ],
              ),
              const SizedBox(height: FrostSpacing.lg),
              SizedBox(
                height: 216,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 4,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: FrostSpacing.sm),
                  itemBuilder: (context, i) => SizedBox(
                    width: 112,
                    child: PosterCard(
                      image: _artwork(i),
                      title: _sample(i),
                      subtitle: '2026',
                      rating: i.isEven ? '8.${i + 4}' : null,
                      watched: i == 1,
                      onTap: () => setState(() => _ambient = i),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: FrostSpacing.lg),
              ContinueCard(
                image: _artwork(2),
                title: _sample(2),
                subtitle: context.tr('剩余 {0}', ['24:10']),
                progress: .42,
                onTap: () {},
                onPlay: () {},
                playLabel: context.tr('播放'),
              ),
              const SizedBox(height: FrostSpacing.lg),
              EpisodeTile(
                image: _artwork(3),
                title: context.tr('第 {0} 集', [3]),
                meta: '48:12',
                overview: _sample(3),
                progress: .6,
                current: true,
                onTap: () {},
              ),
              const SizedBox(height: FrostSpacing.sm),
              EpisodeTile(
                image: _artwork(1),
                title: context.tr('第 {0} 集', [2]),
                meta: '45:03',
                watched: true,
                onTap: () {},
              ),
            ],
          ),
        ),
      ],
    );
    return Material(
      type: MaterialType.transparency,
      child: DefaultTextStyle(
        style: FrostType.bodyLarge.copyWith(color: FrostColors.textPrimary),
        child: AmbientBackdrop(
          itemId: _posters == null ? null : 'frost-demo-$_ambient',
          poster: _artwork(_ambient),
          child: Stack(
            children: [
              Positioned.fill(child: list),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: FrostTabBar.floating(
                  context,
                  FrostTabBar(
                    items: tabs,
                    currentIndex: _tab,
                    onChanged: (index) => setState(() => _tab = index),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
