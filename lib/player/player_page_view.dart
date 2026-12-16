part of 'player_page.dart';

extension _PlayerPageView on _PlayerPageState {
  Widget _titleText(BuildContext context, MediaItem item) {
    final strings = context.strings;
    final title = item.isEpisode && item.seriesName.isNotEmpty
        ? item.seriesName
        : item.localizedName(strings);
    final detail = item.isEpisode
        ? [
            if (item.episodeCode.isNotEmpty) item.episodeCode,
            item.localizedName(strings),
          ].join(' ')
        : '';
    const shadow = [FrostMaterial.videoTextShadow];
    final tv = TvMode.isTelevision(context);
    TextStyle scaled(TextStyle style) =>
        FrostType.scaled(style, television: tv);
    return ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: scaled(
              FrostType.bodyLarge.copyWith(
                color: FrostColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.2,
                shadows: shadow,
              ),
            ),
          ),
          if (detail.isNotEmpty)
            Text(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: scaled(
                FrostType.caption.copyWith(
                  color: FrostColors.textSecondary,
                  shadows: shadow,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _titleLogo(BuildContext context, PlaybackSession session) {
    final api = session.app.api(session.server);
    final logo = session.app.flag('showPreviewImage')
        ? api.artwork(session.item, 'Logo', 600)
        : null;
    final text = _titleText(context, session.item);
    return Semantics(
      label: session.item.localizedDisplayTitle(context.strings),
      child: logo == null
          ? ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: text,
            )
          : ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 168, maxHeight: 40),
              child: SizedBox(
                height: 40,
                child: Artwork(
                  api: api,
                  url: logo,
                  fit: BoxFit.contain,
                  alignment: Alignment.centerLeft,
                  fallback: text,
                ),
              ),
            ),
    );
  }

  Widget _skipButton(PlaybackSession s) {
    return FutureBuilder<List<Json>>(
      key: ObjectKey(s),
      future: s.skipMarkers,
      builder: (context, snapshot) {
        if (!snapshot.hasData || s.closed || s.app.active != s.server) {
          return const SizedBox.shrink();
        }
        final state = s.player.state;
        return SegmentButton(
          progress: s.progress,
          position: () => s.player.state.position.inMilliseconds,
          segments: resolveSegments(
            s.item,
            snapshot.data!,
            state.duration.inMilliseconds,
            intro: skipSeconds(s.app.settings, s.seasonKey, SegmentKind.intro),
            outro: skipSeconds(s.app.settings, s.seasonKey, SegmentKind.outro),
          ),
          focusNode: _segmentFocus,
          restoreFocus: () {
            if (_tv) {
              (controls ? _tvTransportFocus : _tvScreenFocus).requestFocus();
            }
          },
          seek: (target) async {
            if (_canControlPlayback &&
                identical(s, session) &&
                !s.player.state.completed &&
                s.app.active == s.server &&
                s.app.flag('skipSegmentButton') &&
                !menuOpen) {
              await s.seek(target);
            }
          },
        );
      },
    );
  }

  Widget _buildPlayer(BuildContext context) {
    final s = session;
    final app = AppScope.select(
      context,
      (app) => (app.active, app.settingsRevision),
    );
    final skipEnabled =
        s != null &&
        !s.player.state.completed &&
        app?.active == s.server &&
        app?.flag('skipSegmentButton') == true;
    final state = s?.player.state;
    final adjustingTiming = s != null && identical(s, _timingSession);
    final compact = playbackWindow.compact;
    final localControls = !compact && casting == null;
    final touchControls =
        localControls && !_tv && !TvMode.isTelevision(context);
    final fit = !compact && fill ? BoxFit.cover : BoxFit.contain;
    final next = _upNext;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        if (next != null) {
          _dismissNext();
        } else if (_tv && !controls && _segmentFocus.hasFocus) {
          _tvScreenFocus.requestFocus();
        } else if (_tv && controls && _canControlPlayback) {
          _hideTvControls();
        } else {
          unawaited(exit());
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: s == null
            ? const Center(child: CircularProgressIndicator())
            : PlaybackRenderScope(
                surfaceView: s.appleTvPlayer != null,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (s.appleTvPlayer case final player?)
                      KeyedSubtree(key: ObjectKey(s), child: player.video(fit))
                    else
                      Video(
                        key: ObjectKey(s),
                        controller: s.video,
                        controls: NoVideoControls,
                        subtitleViewConfiguration: SubtitleViewConfiguration(
                          style: const SubtitleViewConfiguration().style
                              .copyWith(
                                fontSize: 48,
                                backgroundColor: Colors.transparent,
                                shadows: const [
                                  Shadow(color: Colors.black87, blurRadius: 2),
                                ],
                              ),
                        ),
                        // This page owns lifecycle policy, including visible PiP.
                        pauseUponEnteringBackgroundMode: false,
                        fit: fit,
                      ),
                    if (casting == null && s.captions != null)
                      CaptionOverlay(
                        session: s,
                        controls:
                            localControls && controls && (_tv || !menuOpen),
                        adjustingTiming: adjustingTiming,
                      ),
                    if (localControls &&
                        s.app.flag('danmakuEnabled') &&
                        comments.isNotEmpty)
                      ListenableBuilder(
                        listenable: s.progress,
                        builder: (_, _) => DanmakuLayer(
                          key: ObjectKey(s),
                          comments: comments,
                          interpolationRate:
                              s.appleTvPlayer != null &&
                                  s.ready &&
                                  !switching &&
                                  !exiting &&
                                  s.player.state.playing &&
                                  !s.player.state.buffering &&
                                  !s.player.state.completed
                              ? s.player.state.rate
                              : 0,
                          time:
                              s.player.state.position.inMilliseconds / 1000 +
                              s.app.value('danmakuOffset'),
                          duration:
                              s.app.value('danmakuDuration') *
                              AppState.danmakuDurationScale,
                          fontSize: s.app.value('danmakuFontSize'),
                          area: s.app.value('danmakuArea'),
                          opacity: s.app.value('danmakuOpacity'),
                        ),
                      ),
                    if (touchControls)
                      IgnorePointer(
                        ignoring: switching || exiting,
                        child: PlaybackGestureSurface(
                          key: ObjectKey(s),
                          readPosition: () => s.player.state.position,
                          readDuration: () => s.player.state.duration,
                          seekSecondsPerScreen: s.app.value(
                            'swipeSeekSecondsPerScreen',
                          ),
                          seekEnabled:
                              s.ready &&
                              !s.closed &&
                              s.error == null &&
                              !switching &&
                              !exiting &&
                              !menuOpen &&
                              !playbackWindow.shouldPause,
                          seek: (target) async {
                            if (!mounted ||
                                exiting ||
                                switching ||
                                menuOpen ||
                                playbackWindow.shouldPause ||
                                !identical(session, s) ||
                                s.closed ||
                                !s.ready) {
                              return;
                            }
                            await s.seek(target);
                          },
                          brightness: brightness,
                          readVolume: volume.read,
                          setVolume: volume.set,
                          onStart: () {
                            gestureDragging = true;
                            hide?.cancel();
                            releaseRate();
                          },
                          onEnd: () {
                            gestureDragging = false;
                            armHide();
                          },
                          onError: (_) => toast(context, context.tr('调节失败')),
                          onTap: _toggleControls,
                          onDoubleTap: () => s.player.playOrPause(),
                          onLongPressStart: (details) => _holdRate(
                            s,
                            details.localPosition.dx <
                                    MediaQuery.sizeOf(context).width / 2
                                ? s.app.value('longPressLeftRate')
                                : s.app.value('longPressRightRate'),
                          ),
                          onLongPressEnd: (_) => releaseRate(),
                          onLongPressCancel: releaseRate,
                        ),
                      ),
                    if (localControls &&
                        (switching || s.loading || (state?.buffering ?? false)))
                      Center(
                        child: PlaybackLoadingIndicator(
                          cacheSpeed: s.cacheSpeed,
                        ),
                      ),
                    if (_heldRate case final double rate when touchControls)
                      IgnorePointer(
                        child: SafeArea(
                          left: false,
                          right: false,
                          child: Align(
                            alignment: const Alignment(0, -.32),
                            child: PlaybackPanelFrost(
                              tier: FrostTier.light,
                              radius: 20,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 8,
                              ),
                              child: Semantics(
                                liveRegion: true,
                                child: Text(
                                  '${rate}x',
                                  style: FrostType.h2.copyWith(
                                    color: FrostColors.textPrimary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (localControls && s.error != null)
                      SafeArea(
                        child: FeedbackPane(
                          effect: GlassEffect.playback,
                          title: context.tr('播放失败'),
                          message: readableError(s.error!, context.strings),
                          retry: s.error is FormatException ? null : s.retry,
                          actionLabel: s.error is FormatException
                              ? context.tr('设置')
                              : null,
                          onAction: s.error is FormatException ? more : null,
                        ),
                      ),
                    if (localControls)
                      PlaybackTopBar(
                        visible:
                            (_tv || !menuOpen) &&
                            (controls || s.error != null || s.loading),
                        // DLNA casting exists only on Android / iOS phones;
                        // _dlnaCastingEnabled is false on TV.
                        castButton: _dlnaCastingEnabled && !_tv
                            ? Builder(
                                builder: (trigger) => FrostButton.icon(
                                  key: const ValueKey('player-cast'),
                                  icon: FrostGlyph.cast,
                                  size: FrostSizes.minTouch,
                                  semanticLabel: context.tr('DLNA 投屏'),
                                  tooltip: context.tr('DLNA 投屏'),
                                  onPressed: _canControlPlayback
                                      ? () => cast(trigger)
                                      : null,
                                ),
                              )
                            : null,
                        onClose: exit,
                        titleLogo: _titleLogo(context, s),
                        cacheSpeed: s.cacheSpeed,
                        battery: battery,
                      ),
                    if (localControls && next == null && !switching)
                      PlaybackControlsArea(
                        hidden: adjustingTiming,
                        avoidAndroidFold: skipEnabled,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: PlaybackBottomControls(
                            padding: _tv
                                ? const EdgeInsets.all(28)
                                : const EdgeInsets.fromLTRB(12, 0, 12, 6),
                            skip:
                                skipEnabled &&
                                    _canControlPlayback &&
                                    !menuOpen &&
                                    !adjustingTiming
                                ? _skipButton(s)
                                : null,
                            visible: controls && (_tv || !menuOpen),
                            // While the landscape settings panel covers the
                            // end edge the capsule collapses into a mini bar.
                            mini: _tv ? null : _timeline(s, mini: true),
                            miniVisible: _miniProgressVisible(context),
                            miniEndInset: FrostSizes.sidePanelWidth + 16,
                            child: PlaybackControlSurface(
                              child: LayoutBuilder(
                                builder: (context, c) => Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _timeline(s),
                                    _transport(s, c.maxWidth),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (next != null)
                      NextEpisodeCard(
                        key: ValueKey((s, next.id)),
                        next: next,
                        onCancel: _dismissNext,
                        onPlay: () {
                          if (_upNext?.id != next.id) return;
                          _dismissNext();
                          unawaited(_switchTo(next));
                        },
                      ),
                    if (casting case final tv?)
                      DlnaPlayback(
                        key: _castKey,
                        session: s,
                        renderer: tv,
                        onEnd: _endCasting,
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  bool _miniProgressVisible(BuildContext context) =>
      !_tv &&
      menuOpen &&
      casting == null &&
      MediaQuery.orientationOf(context) == Orientation.landscape;

  Widget _timeline(PlaybackSession s, {bool mini = false}) => ListenableBuilder(
    listenable: s.progress,
    builder: (context, _) {
      final state = s.player.state;
      return PlaybackTimeline(
        key: ValueKey(mini ? 'player-mini-timeline' : 'player-timeline'),
        mini: mini,
        position: drag ?? state.position.inMilliseconds.toDouble(),
        duration: state.duration.inMilliseconds.toDouble(),
        buffer: state.buffer.inMilliseconds.toDouble(),
        playFocus: _tv ? _tvTransportFocus : null,
        onChangeStart: (_) => hide?.cancel(),
        onChanged: _setDrag,
        onChangeEnd: (value) {
          s.seek(Duration(milliseconds: value.round()));
          _setDrag(null);
          armHide();
        },
      );
    },
  );

  Widget _transport(PlaybackSession s, double width) {
    final state = s.player.state;
    final rewindSeconds = s.app.value('rewindSeconds').round();
    final forwardSeconds = s.app.value('forwardSeconds').round();
    final seekKeys = _tv || s.app.flag('showSkipButtons') || width > 600;
    final danmaku = s.app.flag('danmakuEnabled');
    Widget key(
      String label,
      FrostGlyph glyph,
      void Function(BuildContext trigger)? onPressed, {
      Key? key,
    }) => Builder(
      key: key,
      builder: (trigger) => PlaybackControlButton(
        label: label,
        glyph: glyph,
        onPressed: onPressed == null ? null : () => onPressed(trigger),
      ),
    );
    return PlaybackTransportControls(
      playPauseFocusNode: _tv ? _tvTransportFocus : null,
      playing: state.playing,
      rewindSeconds: rewindSeconds,
      forwardSeconds: forwardSeconds,
      showSwitch:
          s.app.flag('showSwitchMediaButton') && queue?.hasContext == true,
      onPrevious: !switching && queue?.adjacent(-1) != null
          ? () => adjacent(-1)
          : null,
      onNext: !switching && queue?.adjacent(1) != null
          ? () => adjacent(1)
          : null,
      onPlayPause: switching || s.loading || s.error != null
          ? null
          : () {
              s.player.playOrPause();
              activity();
            },
      onRewind: !switching && seekKeys
          ? () {
              s.seek(
                s.player.state.position - Duration(seconds: rewindSeconds),
              );
              activity();
            }
          : null,
      onForward: !switching && seekKeys
          ? () {
              s.seek(
                s.player.state.position + Duration(seconds: forwardSeconds),
              );
              activity();
            }
          : null,
      // Spec §5.7 order: speed, episodes, subtitles, danmaku, PiP, more,
      // divider, fullscreen.
      actions: [
        if (_tv || width > 420)
          StreamBuilder<double>(
            stream: s.player.stream.rate,
            builder: (_, _) => Builder(
              builder: (trigger) => PlaybackRateChip(
                key: const ValueKey('player-rate-chip'),
                rate: s.player.state.rate,
                onPressed: switching ? null : () => menus.speeds(trigger),
              ),
            ),
          ),
        if ((_tv || width > 500) && (queue?.items.length ?? 0) > 1)
          key(
            context.tr('选集'),
            FrostGlyph.episodes,
            switching ? null : _episodes,
            key: const ValueKey('player-episodes'),
          ),
        if ((_tv || width > 500) && !s.app.flag('subtitlesInMenu'))
          key(
            context.tr('字幕'),
            FrostGlyph.subtitles,
            subtitles,
            key: const ValueKey('player-subtitles'),
          ),
        if (!s.app.flag('danmakuInMenu'))
          key(
            context.tr('弹幕'),
            danmaku ? FrostGlyph.danmaku : FrostGlyph.danmakuOff,
            (_) => _setDanmaku(!danmaku),
            key: const ValueKey('player-danmaku'),
          ),
        if (!_tv && playbackWindow.supported && !s.app.flag('pipInMenu'))
          key(
            context.tr('小窗'),
            FrostGlyph.pictureInPicture,
            !s.ready || s.error != null || exiting
                ? null
                : (_) => enterPictureInPicture(),
            key: const ValueKey('player-pip'),
          ),
        key(
          context.tr('更多'),
          FrostGlyph.more,
          more,
          key: const ValueKey('player-more'),
        ),
      ],
      fullscreenButton: _tv
          ? null
          : PlaybackControlButton(
              key: const ValueKey('player-fullscreen'),
              label: context.tr(_fullscreen.tooltipKey),
              glyph: _fullscreen.showExitIcon
                  ? FrostGlyph.fullscreenExit
                  : FrostGlyph.fullscreen,
              onPressed: exiting ? null : fullscreen,
            ),
    );
  }
}
