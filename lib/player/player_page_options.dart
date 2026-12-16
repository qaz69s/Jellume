part of 'player_page.dart';

extension _PlayerPageOptions on _PlayerPageState {
  void _seasonDurations(PlaybackSession s, BuildContext trigger) {
    final key = s.seasonKey!;
    final seconds = {
      for (final kind in SegmentKind.values)
        kind.name: skipSeconds(s.app.settings, key, kind),
    };
    bool saving = false;
    _presentMenu(
      context.tr('片头片尾'),
      StatefulBuilder(
        builder: (sheet, refresh) => SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(sheet.tr('无章节标记时生效，0 秒为关闭。')),
              for (final kind in SegmentKind.values) ...[
                Text(
                  sheet.tr(
                    kind == SegmentKind.intro ? '片头 {0} 秒' : '片尾 {0} 秒',
                    [seconds[kind.name]!],
                  ),
                ),
                tvSliderNavigation(
                  sheet,
                  Slider(
                    max: 600,
                    divisions: 600,
                    value: seconds[kind.name]!.toDouble(),
                    onChanged: (value) {
                      if (!saving) {
                        refresh(() => seconds[kind.name] = value.round());
                      }
                    },
                  ),
                ),
              ],
              FilledButton(
                onPressed: () async {
                  if (saving ||
                      !mounted ||
                      session != s ||
                      s.closed ||
                      s.app.active != s.server) {
                    return;
                  }
                  saving = true;
                  try {
                    await s.app.setSetting(key, Map.of(seconds));
                    if (sheet.mounted &&
                        ModalRoute.of(sheet)?.isCurrent == true) {
                      Navigator.pop(sheet);
                    }
                  } catch (_) {
                    if (sheet.mounted) toast(sheet, sheet.tr('保存失败'));
                  } finally {
                    saving = false;
                  }
                },
                child: Text(sheet.tr('保存')),
              ),
            ],
          ),
        ),
      ),
      trigger,
    );
  }

  void _episodes(BuildContext trigger) {
    final episodes = queue!.items;
    final playerRoute = ModalRoute.of(context);
    _presentMenu(
      context.tr('选集'),
      SizedBox(
        height: MediaQuery.sizeOf(context).height * .58,
        child: ListView.builder(
          padding: EdgeInsets.zero,
          itemCount: episodes.length,
          itemBuilder: (context, index) {
            final episode = episodes[index];
            return ListTile(
              title: Text(episode.localizedDisplayTitle(context.strings)),
              trailing: episode.id == item.id
                  ? const Icon(CupertinoIcons.checkmark)
                  : null,
              onTap: () {
                Navigator.of(context).popUntil((r) => r == playerRoute);
                unawaited(_switchTo(episode));
              },
            );
          },
        ),
      ),
      trigger,
    );
  }

  Widget playbackSubmenu(
    IconData icon,
    String title,
    void Function(BuildContext) open, {
    Key? key,
    String? value,
    FrostGlyph? glyph,
  }) => Builder(
    key: key ?? ValueKey(title),
    builder: (trigger) => _tv || glyph == null
        ? ListTile(
            leading: Icon(icon),
            title: Text(title),
            trailing: _menuValue(value, chevron: !_tv),
            onTap: () => open(trigger),
          )
        : FrostListItem(
            icon: glyph,
            iconBackground: const Color(0x00000000),
            title: title,
            value: value == null || value.isEmpty ? null : value,
            chevron: true,
            onTap: () => open(trigger),
          ),
  );

  /// One action row: a ListTile on TV (inside TvFocusHighlight), a frost
  /// list item on phones and tablets.
  Widget _actionRow({
    required IconData icon,
    required FrostGlyph glyph,
    required String title,
    required VoidCallback? onTap,
    String? value,
    Key? key,
  }) => _tv
      ? ListTile(
          key: key,
          leading: Icon(icon),
          title: Text(title),
          trailing: _menuValue(value),
          enabled: onTap != null,
          onTap: onTap,
        )
      : FrostListItem(
          key: key,
          icon: glyph,
          iconBackground: const Color(0x00000000),
          title: title,
          value: value,
          chevron: false,
          onTap: onTap,
        );

  /// A labelled group: header plus flat rows on TV, a frost list group
  /// sitting directly on the panel elsewhere.
  List<Widget> _menuSection(String label, List<Widget> rows) {
    if (rows.isEmpty) return const [];
    if (_tv) return [_menuGroup(label), ...rows];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          FrostSpacing.md,
          FrostSpacing.sm,
          FrostSpacing.md,
          0,
        ),
        child: FrostListGroup(header: label, surface: false, children: rows),
      ),
    ];
  }

  Widget? _menuValue(String? value, {bool chevron = false}) {
    if ((value == null || value.isEmpty) && !chevron) return null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (value != null && value.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 132),
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: Color(0x99ffffff)),
            ),
          ),
        if (chevron) ...[
          const SizedBox(width: 2),
          const Icon(CupertinoIcons.chevron_right, size: 16),
        ],
      ],
    );
  }

  Widget _menuGroup(String label) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          letterSpacing: .4,
          color: Color(0x8cffffff),
        ),
      ),
    ),
  );

  // Wait for the drawer to leave the overlay before asking Android to capture the current activity for picture-in-picture.
  Future<void> _afterMenu(
    BuildContext row,
    Future<void> Function() action,
  ) async {
    final route = ModalRoute.of(row);
    final current = session;
    final media = item;
    if (route == null || !route.isCurrent || current == null) return;
    Navigator.pop(row);
    await route.completed;
    if (!mounted ||
        menuOpen ||
        !_canControlPlayback ||
        session != current ||
        item != media ||
        current.app.active != widget.server ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    await action();
  }

  void more([BuildContext? trigger]) {
    final title = context.tr('设置');
    final s = session!;
    _presentMenu(
      title,
      StreamBuilder(
        stream: s.player.stream.rate,
        builder: (_, _) => ListenableBuilder(
          listenable: Listenable.merge([s, queue, playbackWindow, s.app]),
          builder: (_, _) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final option in _moreOptions())
                  if (_tv)
                    Focus(
                      canRequestFocus: false,
                      child: TvFocusHighlight(radius: 16, child: option),
                    )
                  else
                    option,
              ],
            ),
          ),
        ),
      ),
      trigger,
    );
  }

  List<Widget> _moreOptions() {
    final s = session!;
    final state = s.player.state;
    final audio = s.audioTracks
        .where((track) => track.id == s.audioTrackId)
        .firstOrNull;
    final audioLabel = audio == null || audio.id == 'auto'
        ? context.tr('自动选择')
        : audio.id == 'no'
        ? context.tr('关闭音频')
        : audio.title ?? audio.language ?? '';
    final bitrate = s.bitrate;
    final hasEpisodes = (queue?.items.length ?? 0) > 1;
    void selectRate(double rate) {
      s.selectRate(rate).catchError((Object error) {
        if (mounted && identical(session, s)) {
          toast(context, readableError(error, context.strings));
        }
      });
    }

    final speed = _tv
        ? <Widget>[
            playbackSubmenu(
              CupertinoIcons.speedometer,
              context.tr('倍速'),
              (trigger) => menus.speeds(trigger),
              key: const ValueKey('playback-speed'),
              value: '${PlaybackSpeedSegments.format(state.rate)}×',
            ),
          ]
        : <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                FrostSpacing.md,
                FrostSpacing.xs,
                FrostSpacing.md,
                0,
              ),
              child: Semantics(
                label: context.tr('倍速'),
                container: true,
                child: FrostSegmented<double>(
                  key: const ValueKey('playback-speed'),
                  mode: FrostMode.tint,
                  segments: [
                    for (final rate in {
                      ...PlaybackSpeedSegments.rates,
                      state.rate,
                    }.toList()..sort())
                      FrostSegment(
                        value: rate,
                        label: '${PlaybackSpeedSegments.format(rate)}×',
                      ),
                  ],
                  selected: state.rate,
                  onChanged: switching
                      ? null
                      : (rate) {
                          if (rate != state.rate) selectRate(rate);
                        },
                ),
              ),
            ),
          ];

    final pictureAndSound = <Widget>[
      playbackSubmenu(
        CupertinoIcons.rectangle_stack,
        context.tr('画质'),
        (trigger) => menus.versions(trigger),
        glyph: FrostGlyph.quality,
        value: bitrate == null
            ? context.tr('原画')
            : context.tr('{0} Mbps 转码', [bitrate ~/ 1000000]),
      ),
      _actionRow(
        icon: CupertinoIcons.arrow_up_left_arrow_down_right,
        glyph: FrostGlyph.aspectRatio,
        title: context.tr('画面'),
        value: fill ? context.tr('填充') : context.tr('适应'),
        onTap: () {
          _toggleFill();
          Navigator.pop(context);
        },
      ),
      if (!_appleTv ||
          s.audioTracks.any(
            (track) =>
                track.id.startsWith('av:') || track.id.startsWith('server:'),
          ))
        playbackSubmenu(
          CupertinoIcons.speaker_2,
          context.tr('音轨'),
          (trigger) => menus.audio(trigger),
          glyph: FrostGlyph.audio,
          value: audioLabel,
        ),
      playbackSubmenu(
        CupertinoIcons.captions_bubble,
        context.tr('字幕'),
        subtitles,
        glyph: FrostGlyph.subtitles,
      ),
    ];

    final playback = <Widget>[
      if (s.app.flag('danmakuInMenu'))
        _tv
            ? SwitchListTile.adaptive(
                secondary: const Icon(CupertinoIcons.text_bubble),
                title: Text(context.tr('弹幕')),
                value: s.app.flag('danmakuEnabled'),
                onChanged: _setDanmaku,
              )
            : FrostListItem.toggle(
                key: const ValueKey('playback-danmaku-toggle'),
                icon: FrostGlyph.danmaku,
                iconBackground: const Color(0x00000000),
                title: context.tr('弹幕'),
                toggled: s.app.flag('danmakuEnabled'),
                onToggle: _setDanmaku,
              ),
      if (hasEpisodes)
        playbackSubmenu(
          CupertinoIcons.list_bullet,
          context.tr('选集'),
          _episodes,
          glyph: FrostGlyph.episodes,
          value: item.episodeCode,
        ),
      if (item.isEpisode && s.app.flag('smartContinuation'))
        _tv
            ? ListTile(
                leading: Icon(
                  _stopAfterEpisode
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.circle,
                ),
                title: Text(context.tr('播完停止')),
                selected: _stopAfterEpisode,
                onTap: () {
                  _setStopAfterEpisode(!_stopAfterEpisode);
                  Navigator.pop(context);
                },
              )
            : FrostListItem.toggle(
                key: const ValueKey('playback-stop-after-toggle'),
                icon: FrostGlyph.stopCircle,
                iconBackground: const Color(0x00000000),
                title: context.tr('播完停止'),
                toggled: _stopAfterEpisode,
                // A toggle stays in the panel so the change is visible.
                onToggle: _setStopAfterEpisode,
              ),
      if (item.chapters.isNotEmpty)
        playbackSubmenu(
          CupertinoIcons.bookmark,
          context.tr('章节'),
          (trigger) => menus.chapters(trigger),
          glyph: FrostGlyph.bookmark,
        ),
      if (s.app.flag('skipSegmentButton') &&
          s.app.active == s.server &&
          s.seasonKey != null)
        playbackSubmenu(
          CupertinoIcons.forward_end,
          context.tr('片头片尾'),
          (trigger) => _seasonDurations(s, trigger),
          glyph: FrostGlyph.next,
        ),
      playbackSubmenu(
        CupertinoIcons.text_bubble,
        context.tr('弹幕源'),
        danmakuMenu,
        glyph: FrostGlyph.danmaku,
      ),
      if (!_tv && playbackWindow.supported && s.app.flag('pipInMenu'))
        Builder(
          builder: (row) => _actionRow(
            icon: Icons.picture_in_picture_alt,
            glyph: FrostGlyph.pictureInPicture,
            title: context.tr('小窗'),
            onTap: _canControlPlayback
                ? () => _afterMenu(row, enterPictureInPicture)
                : null,
          ),
        ),
    ];

    final other = <Widget>[
      if (!_appleTv && session!.app.flag('showScreenshotButton'))
        _actionRow(
          icon: CupertinoIcons.camera,
          glyph: FrostGlyph.camera,
          title: context.tr('截图'),
          onTap: () {
            Navigator.pop(context);
            screenshot();
          },
        ),
      playbackSubmenu(
        CupertinoIcons.info_circle,
        context.tr('媒体信息'),
        (trigger) => menu(context.tr('媒体信息'), [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SourceInformation(source: session!.source ?? {}),
          ),
        ], trigger),
        glyph: FrostGlyph.info,
      ),
      if (session!.app.flag('showSwitchMediaButton') &&
          queue?.hasContext == true) ...[
        if (queue!.loading)
          _tv
              ? ListTile(title: Text(context.tr('加载中…')))
              : FrostListItem(title: context.tr('加载中…'), chevron: false),
        if (queue!.error != null)
          _actionRow(
            icon: CupertinoIcons.refresh,
            glyph: FrostGlyph.refresh,
            title: context.tr('选集加载失败，点按重试'),
            onTap: () {
              Navigator.pop(context);
              queue!.load();
            },
          ),
        _actionRow(
          icon: CupertinoIcons.backward_end,
          glyph: FrostGlyph.previous,
          title: context.tr('上一个'),
          onTap: !switching && queue!.adjacent(-1) != null
              ? () {
                  Navigator.pop(context);
                  adjacent(-1);
                }
              : null,
        ),
        _actionRow(
          icon: CupertinoIcons.forward_end_alt,
          glyph: FrostGlyph.next,
          title: context.tr('下一个'),
          onTap: !switching && queue!.adjacent(1) != null
              ? () {
                  Navigator.pop(context);
                  adjacent(1);
                }
              : null,
        ),
      ],
      if (!_appleTv)
        Padding(
          padding: _tv
              ? const EdgeInsets.symmetric(horizontal: 20)
              : const EdgeInsets.symmetric(horizontal: FrostSpacing.md),
          child: Row(
            children: [
              if (_tv)
                const Icon(CupertinoIcons.speaker_1)
              else
                const FrostIcon(
                  FrostGlyph.audio,
                  color: FrostColors.textPrimary,
                ),
              Expanded(
                child: ListenableBuilder(
                  listenable: volume,
                  builder: (context, _) => tvSliderNavigation(
                    context,
                    Slider(
                      key: const ValueKey('system-volume-slider'),
                      value: volume.value ?? 0,
                      max: 100,
                      label: '${(volume.value ?? 0).round()}%',
                      activeColor: _tv ? null : FrostColors.textPrimary,
                      inactiveColor: _tv
                          ? null
                          : FrostColors.textPrimary.withValues(alpha: .18),
                      onChanged: volume.value == null
                          ? null
                          : (v) {
                              volume.set(v).catchError((Object _) {
                                if (context.mounted && !exiting) {
                                  toast(context, context.tr('调节失败'));
                                }
                              });
                            },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
    ];

    return [
      ...speed,
      ..._menuSection(context.tr('画面与声音'), pictureAndSound),
      ..._menuSection(context.tr('播放'), playback),
      ..._menuSection(context.tr('其他'), other),
    ];
  }
}
