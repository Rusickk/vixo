import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_hdr/media_kit_hdr.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:window_manager/window_manager.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/icons/vixo_icons.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/platform/window_config.dart';
import '../../../core/services/hls_quality_parser.dart';
import '../../../core/services/youtube_stream_resolver.dart';
import '../../../core/settings/vixo_settings.dart';
import '../../../core/theme/vixo_colors.dart';
import '../../../core/theme/vixo_spacing.dart';
import '../../../core/theme/vixo_typography.dart';
import '../../../core/widgets/vixo_back_button.dart';
import '../../../core/widgets/vixo_bottom_sheet.dart';

class _MpvTrackMeta {
  const _MpvTrackMeta({
    required this.id,
    required this.type,
    this.title,
    this.lang,
    this.codec,
    this.channels,
    this.forced = false,
  });

  final String id;
  final String type;
  final String? title;
  final String? lang;
  final String? codec;
  final int? channels;
  final bool forced;
}

/// Fullscreen AMOLED Vixo Video Player:
/// - Windows 10+: media_kit_hdr (libmpv gpu-next + libplacebo + libdovi on native D3D11
///   surface with transparent Flutter window) for true Dolby Vision Profile 5/8 & HDR10.
/// - Android / fallback: media_kit_video hardware-accelerated Video widget.
/// - Cinema UI matching the reference layout (top back/fit + centered title + settings gear;
///   borderless center transport; time/remaining above seekbar; bottom lock + audio/CC pills).
class PlayerPage extends StatefulWidget {
  const PlayerPage({
    super.key,
    required this.url,
    this.youtubeKey,
    this.title,
    this.subtitle,
  });

  final String url;
  final String? youtubeKey;
  final String? title;
  final String? subtitle;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  static const Set<String> _imageCodecs = {
    'mjpeg',
    'jpeg',
    'jpg',
    'png',
    'bmp',
    'webp',
    'gif',
    'tiff',
    'image',
  };

  late final Player _player;
  HdrVideoController? _hdrController;
  VideoController? _fallbackController;
  bool _useHdrSurface = false;
  bool _disposed = false;

  final FocusNode _focusNode = FocusNode();
  final List<StreamSubscription<dynamic>> _subs = [];

  final ValueNotifier<Duration> _positionNotifier = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> _durationNotifier = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> _bufferNotifier = ValueNotifier(Duration.zero);

  bool _playing = false;
  bool _buffering = true;
  double _volume = 100;
  double _rate = 1.0;
  Tracks _tracks = const Tracks();
  Track _activeTrack = const Track();
  Map<String, _MpvTrackMeta> _audioMeta = const {};
  Map<String, _MpvTrackMeta> _subMeta = const {};
  List<YoutubeQualityOption> _ytQualities = const [];
  int _ytQualityIndex = 0;
  String? _error;

  bool _controlsVisible = true;
  bool _locked = false;
  bool _seeking = false;
  BoxFit _fit = BoxFit.contain;
  bool _isFullscreen = false;
  Timer? _hideTimer;

  bool get _isMobilePlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  List<VideoTrack> get _selectableVideoTracks => _tracks.video.where((t) {
        if (t.id == 'auto' || t.id == 'no') return false;
        final codec = (t.codec ?? '').toLowerCase();
        if (_imageCodecs.any((c) => codec.contains(c))) return false;
        if (t.h == null || t.h! <= 0) return false;
        return true;
      }).toList();

  List<AudioTrack> get _selectableAudioTracks => _tracks.audio
      .where((t) => t.id != 'auto' && t.id != 'no')
      .toList();

  List<SubtitleTrack> get _selectableSubtitleTracks => _tracks.subtitle
      .where((t) => t.id != 'auto' && t.id != 'no')
      .toList();

  @override
  void initState() {
    super.initState();

    _player = Player(
      configuration: const PlayerConfiguration(
        bufferSize: 64 * 1024 * 1024,
        libass: true,
      ),
    );

    _bindStreams();
    _enterImmersiveIfMobile();
    _initOutputAndOpen();

    _scheduleHideControls();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  Future<void> _initOutputAndOpen() async {
    final eligibility = await hdrSurfaceEligibility();
    debugPrint(
      '[VixoPlayer] hdrSurfaceEligibility: eligible=${eligibility.eligible} reason=${eligibility.reason}',
    );
    if (_disposed) return;

    if (eligibility.eligible) {
      // Make Windows host window transparent so D3D11 gpu-next surface shows through
      if (WindowConfig.useCustomTitleBar) {
        await WindowConfig.prepareForHdrPlayer();
      }

      final hdr = HdrVideoController(_player);
      setState(() {
        _hdrController = hdr;
        _useHdrSurface = true;
      });

      final attach = await hdr.attach();
      debugPrint('[VixoPlayer] hdr.attach() => $attach');
      if (_disposed) return;

      if (attach == HdrAttachResult.attached) {
        WindowConfig.setHdrHostWindowRounded(!_isFullscreen);
        await _configureMpvProperties(isHdrSurface: true);
        final opened = await _openInitialMedia();
        if (_disposed || !opened) return;
        final start = await hdr.awaitVideoOutput();
        debugPrint('[VixoPlayer] hdr.awaitVideoOutput() => $start');
        if (_disposed) return;
        if (start == HdrOutputStart.started) {
          return;
        }
      }

      // Fallback if HDR surface failed
      await hdr.detach();
      if (WindowConfig.useCustomTitleBar) {
        await WindowConfig.restoreAfterPlayer(
          micaEnabled: VixoSettings.instance.useWindowsMica,
        );
      }
      if (_disposed) return;
    }

    await _configureMpvProperties(isHdrSurface: false);
    _fallbackController = VideoController(
      _player,
      configuration: const VideoControllerConfiguration(
        enableHardwareAcceleration: true,
      ),
    );
    if (mounted) {
      setState(() {
        _hdrController = null;
        _useHdrSurface = false;
      });
    }
    await _openInitialMedia();
  }

  Future<bool> _openInitialMedia() async {
    final ytKey = widget.youtubeKey?.trim();
    if (ytKey != null && ytKey.isNotEmpty) {
      try {
        if (mounted) {
          setState(() {
            _buffering = true;
            _error = null;
          });
        }
        final resolved = await YoutubeStreamResolver.resolve(ytKey);
        if (_disposed) return false;
        if (mounted) {
          setState(() {
            _ytQualities = resolved.qualities;
            _ytQualityIndex = resolved.initialIndex;
          });
        }
        await _openYoutubeQuality(resolved.initialIndex);
        return true;
      } catch (e) {
        debugPrint('[VixoPlayer] YouTube resolve error: $e');
        if (mounted && !_disposed) {
          setState(() {
            _buffering = false;
            _error = e.toString();
          });
        }
        return false;
      }
    }

    if (widget.url.trim().isNotEmpty) {
      final rawUrl = widget.url.trim();
      final hlsMaster = await HlsQualityParser.tryParseMaster(rawUrl);
      if (_disposed) return false;
      if (hlsMaster != null) {
        if (mounted) {
          setState(() {
            _ytQualities = hlsMaster.qualities;
            _ytQualityIndex = hlsMaster.initialIndex;
          });
        }
        await _openYoutubeQuality(hlsMaster.initialIndex);
        return true;
      }

      await _player.open(Media(rawUrl), play: true);
      return true;
    }
    return false;
  }

  Future<void> _openYoutubeQuality(int index, {Duration? seekTo}) async {
    if (index < 0 || index >= _ytQualities.length || _disposed) return;
    final option = _ytQualities[index];
    if (mounted) {
      setState(() {
        _ytQualityIndex = index;
        _buffering = true;
        _error = null;
      });
    }

    final platform = _player.platform;
    if (platform is NativePlayer) {
      if (option.userAgent != null && option.userAgent!.isNotEmpty) {
        await platform.setProperty('user-agent', option.userAgent!);
      }
      await platform.setProperty('audio-files', option.audioUrl ?? '');
    }

    debugPrint(
      '[VixoPlayer] Opening YT ${option.label} '
      '(hasAudio=${option.audioUrl != null})',
    );

    await _player.open(
      Media(
        option.videoUrl,
        httpHeaders: option.userAgent != null && option.userAgent!.isNotEmpty
            ? {'User-Agent': option.userAgent!}
            : null,
      ),
      play: true,
    );

    if (seekTo != null && seekTo > const Duration(seconds: 1)) {
      // Wait briefly for libmpv demuxer to initialize before seeking
      StreamSubscription<Duration>? sub;
      sub = _player.stream.duration.listen((dur) {
        if (dur > Duration.zero && !_disposed) {
          sub?.cancel();
          _player.seek(seekTo);
        }
      });
      Future.delayed(const Duration(seconds: 6), () => sub?.cancel());
    }
  }

  Future<void> _configureMpvProperties({required bool isHdrSurface}) async {
    final platform = _player.platform;
    if (platform is NativePlayer) {
      if (!isHdrSurface) {
        await platform.setProperty('hwdec', 'auto-safe');
      }
      await platform.setProperty('audio-channels', 'auto-safe');
      await platform.setProperty('demuxer-readahead-secs', '30');
      await platform.setProperty('sub-auto', 'fuzzy');
      await platform.setProperty('sub-font', 'Onest');
      await platform.setProperty('sub-font-size', '44');
    }
  }

  Future<void> _refreshMpvTrackList() async {
    final platform = _player.platform;
    if (platform is! NativePlayer) return;
    try {
      final raw = await platform.getProperty('track-list');
      if (raw.isEmpty || _disposed) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;

      final audio = <String, _MpvTrackMeta>{};
      final subs = <String, _MpvTrackMeta>{};

      for (final item in decoded) {
        if (item is! Map) continue;
        final type = item['type']?.toString() ?? '';
        final id = item['id']?.toString() ?? '';
        if (id.isEmpty) continue;

        final meta = _MpvTrackMeta(
          id: id,
          type: type,
          title: item['title']?.toString().trim(),
          lang: item['lang']?.toString().trim(),
          codec: item['codec']?.toString().trim(),
          channels: (item['demux-channel-count'] as num?)?.toInt(),
          forced: item['forced'] == true,
        );

        if (type == 'audio') {
          audio[id] = meta;
        } else if (type == 'sub') {
          subs[id] = meta;
        }
      }

      if (mounted) {
        setState(() {
          _audioMeta = audio;
          _subMeta = subs;
        });
      }
    } catch (_) {
      // Non-fatal
    }
  }

  void _bindStreams() {
    _subs.addAll([
      _player.stream.playing.listen((v) {
        if (!mounted) return;
        setState(() {
          _playing = v;
          if (v) _error = null;
        });
        if (v) _scheduleHideControls();
      }),
      _player.stream.buffering.listen((v) {
        if (!mounted) return;
        setState(() => _buffering = v);
      }),
      _player.stream.position.listen((v) {
        if (!mounted || _seeking) return;
        _positionNotifier.value = v;
      }),
      _player.stream.duration.listen((v) {
        if (!mounted) return;
        _durationNotifier.value = v;
        if (v > Duration.zero && _error != null) {
          setState(() => _error = null);
        }
      }),
      _player.stream.buffer.listen((v) {
        if (!mounted) return;
        _bufferNotifier.value = v;
      }),
      _player.stream.volume.listen((v) {
        if (!mounted) return;
        _volume = v;
      }),
      _player.stream.rate.listen((v) {
        if (!mounted) return;
        setState(() => _rate = v);
      }),
      _player.stream.tracks.listen((v) {
        if (!mounted) return;
        setState(() => _tracks = v);
        _refreshMpvTrackList();
      }),
      _player.stream.track.listen((v) {
        if (!mounted) return;
        setState(() => _activeTrack = v);
      }),
      _player.stream.error.listen((msg) {
        if (!mounted || msg.isEmpty) return;
        debugPrint('[VixoPlayer] mpv error: $msg');
        // Ignore transient non-fatal mpv warnings once media has loaded/started
        if (_playing || _durationNotifier.value > Duration.zero) return;
        setState(() {
          _buffering = false;
          _error = msg;
        });
      }),
    ]);
  }

  void _enterImmersiveIfMobile() {
    if (!_isMobilePlatform) return;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
    ]);
  }

  void _restoreSystemUi() {
    if (_isMobilePlatform) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
    if (WindowConfig.useCustomTitleBar) {
      WindowConfig.restoreAfterPlayer(
        micaEnabled: VixoSettings.instance.useWindowsMica,
      );
      if (_isFullscreen) {
        windowManager.setFullScreen(false);
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _hideTimer?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    _restoreSystemUi();
    _positionNotifier.dispose();
    _durationNotifier.dispose();
    _bufferNotifier.dispose();
    _focusNode.dispose();

    final hdr = _hdrController;
    if (hdr != null) {
      hdr.detach().whenComplete(_player.dispose);
    } else {
      _player.dispose();
    }
    super.dispose();
  }

  void _scheduleHideControls() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _playing && !_seeking) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _showControlsTemporarily() {
    if (!_controlsVisible) {
      setState(() => _controlsVisible = true);
    }
    _scheduleHideControls();
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) _scheduleHideControls();
  }

  void _seekRelative(int seconds) {
    final totalMs = _durationNotifier.value.inMilliseconds;
    final currentMs = _positionNotifier.value.inMilliseconds;
    final targetMs = (currentMs + seconds * 1000).clamp(
      0,
      totalMs > 0 ? totalMs : 1 << 30,
    );
    final target = Duration(milliseconds: targetMs);
    _positionNotifier.value = target;
    _player.seek(target);
    _showControlsTemporarily();
  }

  Future<void> _toggleFullscreen() async {
    if (!WindowConfig.useCustomTitleBar) return;
    final next = !_isFullscreen;
    await windowManager.setFullScreen(next);
    WindowConfig.setHdrHostWindowRounded(!next);
    if (mounted) {
      setState(() => _isFullscreen = next);
      _showControlsTemporarily();
    }
  }

  void _toggleFit() {
    setState(() {
      _fit = _fit == BoxFit.contain ? BoxFit.cover : BoxFit.contain;
    });
    _showControlsTemporarily();
  }

  void _closePlayer() {
    if (_isFullscreen && WindowConfig.useCustomTitleBar) {
      _toggleFullscreen();
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  KeyEventResult _handleKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.escape) {
      if (_locked) {
        setState(() => _locked = false);
        _showControlsTemporarily();
      } else {
        _closePlayer();
      }
      return KeyEventResult.handled;
    }
    if (_locked) return KeyEventResult.ignored;

    if (key == LogicalKeyboardKey.space) {
      _player.playOrPause();
      _showControlsTemporarily();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _seekRelative(10);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      _seekRelative(-10);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      _player.setVolume((_volume + 10).clamp(0, 100));
      _showControlsTemporarily();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _player.setVolume((_volume - 10).clamp(0, 100));
      _showControlsTemporarily();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyF) {
      _toggleFullscreen();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyM) {
      _player.setVolume(_volume > 0 ? 0 : 100);
      _showControlsTemporarily();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _openAudioSheet() async {
    await _refreshMpvTrackList();
    if (!mounted) return;
    final strings = AppStrings.of(context);
    final tracks = _selectableAudioTracks;

    await showVixoBottomSheet<void>(
      context: context,
      title: strings.audioTracks,
      scrollable: true,
      builder: (sheetCtx, scrollController) {
        if (tracks.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              strings.noTracks,
              textAlign: TextAlign.center,
              style: VixoTypography.bodySmall,
            ),
          );
        }
        return ListView.separated(
          controller: scrollController,
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          itemCount: tracks.length,
          separatorBuilder: (_, _) => const SizedBox(height: 6),
          itemBuilder: (ctx, i) {
            final t = tracks[i];
            final meta = _audioMeta[t.id];
            final selected = _activeTrack.audio.id == t.id;
            return _SheetOptionRow(
              label: _formatAudioLabel(t, meta, i),
              subtitle: _formatAudioSubtitle(t, meta),
              selected: selected,
              onTap: () {
                _player.setAudioTrack(t);
                Navigator.of(sheetCtx).pop();
              },
            );
          },
        );
      },
    );
  }

  Future<void> _openSubtitleSheet() async {
    await _refreshMpvTrackList();
    if (!mounted) return;
    final strings = AppStrings.of(context);
    final tracks = _selectableSubtitleTracks;

    await showVixoBottomSheet<void>(
      context: context,
      title: strings.subtitles,
      scrollable: true,
      builder: (sheetCtx, scrollController) {
        return ListView.separated(
          controller: scrollController,
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          itemCount: tracks.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 6),
          itemBuilder: (ctx, i) {
            if (i == 0) {
              final off = _activeTrack.subtitle.id == 'no';
              return _SheetOptionRow(
                label: strings.offLabel,
                selected: off,
                onTap: () {
                  _player.setSubtitleTrack(SubtitleTrack.no());
                  Navigator.of(sheetCtx).pop();
                },
              );
            }
            final t = tracks[i - 1];
            final meta = _subMeta[t.id];
            final selected = _activeTrack.subtitle.id == t.id;
            return _SheetOptionRow(
              label: _formatSubtitleLabel(t, meta, i - 1),
              subtitle: _formatSubtitleMeta(t, meta),
              selected: selected,
              onTap: () {
                _player.setSubtitleTrack(t);
                Navigator.of(sheetCtx).pop();
              },
            );
          },
        );
      },
    );
  }

  Future<void> _openSettingsSheet() async {
    final strings = AppStrings.of(context);

    await showVixoBottomSheet<void>(
      context: context,
      title: strings.playerSettings,
      scrollable: true,
      builder: (sheetCtx, scrollController) {
        return ListView(
          controller: scrollController,
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            _SheetOptionRow(
              label: strings.playbackSpeed,
              subtitle:
                  '${_rate == _rate.roundToDouble() ? _rate.toInt() : _rate}×',
              selected: false,
              onTap: () {
                Navigator.of(sheetCtx).pop();
                _openSpeedSheet();
              },
            ),
            const SizedBox(height: 8),
            _SheetOptionRow(
              label: strings.aspectRatio,
              subtitle:
                  _fit == BoxFit.contain ? strings.fitContain : strings.fitCover,
              selected: false,
              onTap: () {
                Navigator.of(sheetCtx).pop();
                _toggleFit();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _openQualitySheet() async {
    final strings = AppStrings.of(context);

    if (_ytQualities.isNotEmpty) {
      await showVixoBottomSheet<void>(
        context: context,
        title: strings.videoQuality,
        scrollable: true,
        builder: (sheetCtx, scrollController) {
          return ListView.separated(
            controller: scrollController,
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: _ytQualities.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (ctx, i) {
              final q = _ytQualities[i];
              final selected = i == _ytQualityIndex;
              return _SheetOptionRow(
                label: q.label,
                selected: selected,
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  if (!selected) {
                    _openYoutubeQuality(i, seekTo: _positionNotifier.value);
                  }
                },
              );
            },
          );
        },
      );
      return;
    }

    final tracks = _selectableVideoTracks;

    await showVixoBottomSheet<void>(
      context: context,
      title: strings.videoQuality,
      scrollable: true,
      builder: (sheetCtx, scrollController) {
        return ListView.separated(
          controller: scrollController,
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          itemCount: tracks.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 6),
          itemBuilder: (ctx, i) {
            if (i == 0) {
              final auto = _activeTrack.video.id == 'auto';
              return _SheetOptionRow(
                label: strings.autoLabel,
                selected: auto,
                onTap: () {
                  _player.setVideoTrack(VideoTrack.auto());
                  Navigator.of(sheetCtx).pop();
                },
              );
            }
            final t = tracks[i - 1];
            final selected = _activeTrack.video.id == t.id;
            return _SheetOptionRow(
              label: _formatVideoTrack(t, i - 1),
              subtitle: _formatVideoMeta(t),
              selected: selected,
              onTap: () {
                _player.setVideoTrack(t);
                Navigator.of(sheetCtx).pop();
              },
            );
          },
        );
      },
    );
  }

  Future<void> _openSpeedSheet() async {
    final strings = AppStrings.of(context);
    const speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

    await showVixoBottomSheet<void>(
      context: context,
      title: strings.playbackSpeed,
      scrollable: true,
      builder: (sheetCtx, scrollController) {
        return ListView.separated(
          controller: scrollController,
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          itemCount: speeds.length,
          separatorBuilder: (_, _) => const SizedBox(height: 6),
          itemBuilder: (ctx, i) {
            final speed = speeds[i];
            final selected = (_rate - speed).abs() < 0.01;
            return _SheetOptionRow(
              label:
                  '${speed == speed.roundToDouble() ? speed.toInt() : speed}×',
              selected: selected,
              onTap: () {
                _player.setRate(speed);
                Navigator.of(sheetCtx).pop();
              },
            );
          },
        );
      },
    );
  }

  String _displayTitle() {
    if (widget.title != null && widget.title!.trim().isNotEmpty) {
      return widget.title!.trim();
    }
    final uri = Uri.tryParse(widget.url);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      final last = Uri.decodeComponent(uri.pathSegments.last);
      if (last.isNotEmpty) return last;
    }
    return widget.url;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isDesktop =
        MediaQuery.sizeOf(context).width >= VixoSpacing.desktopBreakpoint;

    return ExcludeSemantics(
      child: Focus(
        focusNode: _focusNode,
        onKeyEvent: _handleKey,
        child: Material(
        color: _useHdrSurface ? Colors.transparent : VixoColors.background,
        child: MouseRegion(
          onHover: (_) {
            if (!_locked) _showControlsTemporarily();
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Native D3D11 HDR/Dolby Vision surface (Windows) or Video (Android)
              if (_useHdrSurface && _hdrController != null)
                HdrVideo(
                  controller: _hdrController!,
                  fit: _fit == BoxFit.cover
                      ? HdrVideoFit.cover
                      : HdrVideoFit.contain,
                )
              else if (_fallbackController != null)
                Center(
                  child: Video(
                    controller: _fallbackController!,
                    controls: NoVideoControls,
                    fit: _fit,
                    fill: VixoColors.background,
                    subtitleViewConfiguration: const SubtitleViewConfiguration(
                      style: TextStyle(
                        fontFamily: 'Onest',
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        height: 1.35,
                        backgroundColor: Color(0x88000000),
                      ),
                      padding: EdgeInsets.fromLTRB(24, 0, 24, 40),
                    ),
                  ),
                ),

              // Tap layer
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: _toggleControls,
                  onDoubleTap: _locked ? null : _toggleFullscreen,
                ),
              ),

              // Buffering indicator (white Lottie stars animation)
              if (_buffering && _error == null)
                Center(
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: ColorFiltered(
                        colorFilter: const ColorFilter.mode(
                          Colors.white,
                          BlendMode.srcIn,
                        ),
                        child: Lottie.asset(
                          'assets/animations/loader.json',
                          width: 110,
                          height: 110,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),

              // Error message
              if (_error != null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          strings.playerError,
                          style: VixoTypography.subheading,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: VixoTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),

              // Locked overlay (only shows small unlock pill on tap)
              if (_locked)
                IgnorePointer(
                  ignoring: !_controlsVisible,
                  child: AnimatedOpacity(
                    opacity: _controlsVisible ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 180),
                    child: SafeArea(
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: Padding(
                          padding: EdgeInsets.all(isDesktop ? 28 : 16),
                          child: _GlassPillButton(
                            iconAsset: VixoIcons.unlocked,
                            label: strings.unlockScreen,
                            onTap: () {
                              setState(() => _locked = false);
                              _showControlsTemporarily();
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                // Cinema controls overlay matching the reference screenshot
                IgnorePointer(
                  ignoring: !_controlsVisible,
                  child: AnimatedOpacity(
                    opacity: _controlsVisible ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.0, 0.28, 0.68, 1.0],
                          colors: [
                            Colors.black.withValues(alpha: 0.72),
                            Colors.transparent,
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.80),
                          ],
                        ),
                      ),
                      child: SafeArea(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isDesktop ? 28 : 18,
                            vertical: isDesktop ? 20 : 14,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // TOP BAR: [Back + Fit] --- [Centered Title] --- [Settings Gear]
                              SizedBox(
                                height: 46,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Left back button
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: VixoBackButton(
                                        size: 42,
                                        onTap: _closePlayer,
                                      ),
                                    ),

                                    // Centered title + optional subtitle
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 112,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            _displayTitle(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            textAlign: TextAlign.center,
                                            style: VixoTypography.subheading
                                                .copyWith(
                                                  fontSize: isDesktop ? 18 : 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          if (widget.subtitle != null &&
                                              widget.subtitle!.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              widget.subtitle!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                              style: VixoTypography.caption
                                                  .copyWith(
                                                    color: Colors.white
                                                        .withValues(alpha: 0.72),
                                                  ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),

                                    // Right settings gear
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: _CircleActionButton(
                                        size: 42,
                                        onTap: _openSettingsSheet,
                                        child: VixoIcon(
                                          VixoIcons.settings.linear,
                                          size: 20,
                                          color: VixoColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // CENTER TRANSPORT: clean borderless icons (-10s | Play/Pause | +10s)
                              // Hidden while buffering or showing an error.
                              if (_error == null && !_buffering)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _SkipTenButton(
                                      forward: false,
                                      onTap: () => _seekRelative(-10),
                                    ),
                                    const SizedBox(width: 56),
                                    _BorderlessPlayPause(
                                      playing: _playing,
                                      onTap: () {
                                        _player.playOrPause();
                                        _showControlsTemporarily();
                                      },
                                    ),
                                    const SizedBox(width: 56),
                                    _SkipTenButton(
                                      forward: true,
                                      onTap: () => _seekRelative(10),
                                    ),
                                  ],
                                )
                              else
                                const SizedBox.shrink(),

                              // BOTTOM AREA: timecodes -> seekbar -> [Lock] ... [Audio, CC, Full]
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _PlayerSeekBar(
                                    positionNotifier: _positionNotifier,
                                    durationNotifier: _durationNotifier,
                                    bufferNotifier: _bufferNotifier,
                                    onSeekStart: () {
                                      _hideTimer?.cancel();
                                      _seeking = true;
                                    },
                                    onSeekEnd: (target) {
                                      _player.seek(target);
                                      _positionNotifier.value = target;
                                      _seeking = false;
                                      _scheduleHideControls();
                                    },
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      // Left: Lock pill
                                      _GlassPillButton(
                                        iconAsset: VixoIcons.lock,
                                        label: strings.lockScreen,
                                        onTap: () {
                                          setState(() {
                                            _locked = true;
                                            _controlsVisible = false;
                                          });
                                        },
                                      ),

                                      // Right: Audio, Subtitles (CC), Quality (if >1), Fullscreen (Windows)
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (_ytQualities.length > 1 ||
                                              _selectableVideoTracks.length > 1) ...[
                                            _GlassPillButton(
                                              label: _activeQualityShortLabel(),
                                              onTap: _openQualitySheet,
                                            ),
                                            const SizedBox(width: 10),
                                          ],
                                          if (_selectableAudioTracks.length > 1) ...[
                                            _CircleActionButton(
                                              size: 42,
                                              onTap: _openAudioSheet,
                                              child: const VixoIcon(
                                                VixoIcons.music,
                                                size: 19,
                                                color: VixoColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                          ],
                                          if (_selectableSubtitleTracks.isNotEmpty) ...[
                                            _CircleActionButton(
                                              size: 42,
                                              onTap: _openSubtitleSheet,
                                              child: const VixoIcon(
                                                VixoIcons.subtitles,
                                                size: 20,
                                                color: VixoColors.textPrimary,
                                              ),
                                            ),
                                            if (WindowConfig.useCustomTitleBar)
                                              const SizedBox(width: 10),
                                          ],
                                          if (WindowConfig.useCustomTitleBar)
                                            _CircleActionButton(
                                              size: 42,
                                              onTap: _toggleFullscreen,
                                              child: VixoIcon(
                                                _isFullscreen
                                                    ? VixoIcons.scaleDown
                                                    : VixoIcons.scaleUp,
                                                size: 19,
                                                color: VixoColors.textPrimary,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  String _activeQualityShortLabel() {
    if (_ytQualities.isNotEmpty) {
      return '${_ytQualities[_ytQualityIndex].height}p';
    }
    final h = _activeTrack.video.h;
    if (h != null && h > 0) return '${h}p';
    return 'HD';
  }

  static String _langName(String? code) {
    if (code == null || code.isEmpty) return '';
    return switch (code.toLowerCase()) {
      'ru' || 'rus' => 'Русский',
      'en' || 'eng' => 'English',
      'uk' || 'ukr' => 'Українська',
      'ja' || 'jpn' => '日本語',
      'de' || 'ger' || 'deu' => 'Deutsch',
      'fr' || 'fre' || 'fra' => 'Français',
      'es' || 'spa' => 'Español',
      'it' || 'ita' => 'Italiano',
      'ko' || 'kor' => '한국어',
      'zh' || 'chi' || 'zho' => '中文',
      'pl' || 'pol' => 'Polski',
      'tr' || 'tur' => 'Türkçe',
      _ => code.toUpperCase(),
    };
  }

  static String _prettyCodec(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    return switch (raw.toLowerCase()) {
      'eac3' => 'Dolby Digital+',
      'truehd' => 'Dolby TrueHD',
      'ac3' => 'Dolby Digital',
      'dts' => 'DTS',
      'aac' => 'AAC',
      'opus' => 'Opus',
      'flac' => 'FLAC',
      'subrip' || 'srt' => 'SRT',
      'ass' || 'ssa' => 'ASS',
      'hdmv_pgs_subtitle' || 'pgs' => 'PGS',
      'webvtt' || 'vtt' => 'VTT',
      _ => raw.toUpperCase(),
    };
  }

  static String _formatChannels(int? count, String? raw) {
    if (count != null) {
      return switch (count) {
        1 => '1.0',
        2 => '2.0',
        6 => '5.1',
        8 => '7.1',
        _ => '${count}ch',
      };
    }
    return raw ?? '';
  }

  static String _formatAudioLabel(
    AudioTrack t,
    _MpvTrackMeta? meta,
    int index,
  ) {
    final title = (meta?.title?.isNotEmpty == true ? meta!.title : t.title)?.trim();
    final lang = _langName(meta?.lang ?? t.language);
    if (title != null && title.isNotEmpty) {
      return lang.isNotEmpty && !title.toLowerCase().contains(lang.toLowerCase())
          ? '$title ($lang)'
          : title;
    }
    if (lang.isNotEmpty) return lang;
    return 'Audio ${index + 1}';
  }

  static String? _formatAudioSubtitle(AudioTrack t, _MpvTrackMeta? meta) {
    final parts = <String>[];
    final codec = _prettyCodec(meta?.codec ?? t.codec);
    if (codec.isNotEmpty) parts.add(codec);
    final ch = _formatChannels(meta?.channels, t.channels);
    if (ch.isNotEmpty) parts.add(ch);
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static String _formatSubtitleLabel(
    SubtitleTrack t,
    _MpvTrackMeta? meta,
    int index,
  ) {
    final title = (meta?.title?.isNotEmpty == true ? meta!.title : t.title)?.trim();
    final lang = _langName(meta?.lang ?? t.language);
    if (title != null && title.isNotEmpty) {
      return lang.isNotEmpty && !title.toLowerCase().contains(lang.toLowerCase())
          ? '$title ($lang)'
          : title;
    }
    if (lang.isNotEmpty) return lang;
    return 'Subtitle ${index + 1}';
  }

  static String? _formatSubtitleMeta(SubtitleTrack t, _MpvTrackMeta? meta) {
    final parts = <String>[];
    final codec = _prettyCodec(meta?.codec ?? t.codec);
    if (codec.isNotEmpty) parts.add(codec);
    if (meta?.forced == true) parts.add('Forced');
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static String _formatVideoTrack(VideoTrack t, int index) {
    if (t.h != null && t.h! > 0) {
      return '${t.h}p${t.fps != null && t.fps! > 30 ? ' ${t.fps!.round()}fps' : ''}';
    }
    return t.title?.trim().isNotEmpty == true
        ? t.title!.trim()
        : 'Video ${index + 1}';
  }

  static String? _formatVideoMeta(VideoTrack t) {
    final meta = <String>[];
    if (t.codec != null && t.codec!.isNotEmpty) meta.add(t.codec!.toUpperCase());
    if (t.bitrate != null && t.bitrate! > 0) {
      meta.add('${(t.bitrate! / 1000000).toStringAsFixed(1)} Mbps');
    }
    return meta.isEmpty ? null : meta.join(' · ');
  }
}

/// Timecodes (current left, remaining `-MM:SS` right) ABOVE slim seekbar.
class _PlayerSeekBar extends StatefulWidget {
  const _PlayerSeekBar({
    required this.positionNotifier,
    required this.durationNotifier,
    required this.bufferNotifier,
    required this.onSeekStart,
    required this.onSeekEnd,
  });

  final ValueNotifier<Duration> positionNotifier;
  final ValueNotifier<Duration> durationNotifier;
  final ValueNotifier<Duration> bufferNotifier;
  final VoidCallback onSeekStart;
  final ValueChanged<Duration> onSeekEnd;

  @override
  State<_PlayerSeekBar> createState() => _PlayerSeekBarState();
}

class _PlayerSeekBarState extends State<_PlayerSeekBar> {
  bool _dragging = false;
  double _dragMs = 0;

  static String _fmt(Duration d) {
    final totalSec = d.inSeconds.clamp(0, 864000);
    final h = totalSec ~/ 3600;
    final m = (totalSec % 3600) ~/ 60;
    final s = totalSec % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    if (h > 0) return '$h:$mm:$ss';
    return '$m:$ss';
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ListenableBuilder(
        listenable: Listenable.merge([
          widget.positionNotifier,
          widget.durationNotifier,
          widget.bufferNotifier,
        ]),
        builder: (context, _) {
          final duration = widget.durationNotifier.value;
          final totalMs = duration.inMilliseconds.toDouble();
          final posMs = _dragging
              ? _dragMs
              : widget.positionNotifier.value.inMilliseconds
                    .toDouble()
                    .clamp(0.0, totalMs > 0 ? totalMs : 1.0);
          final posDur = Duration(milliseconds: posMs.round());
          final remDur = duration > posDur ? duration - posDur : Duration.zero;
          final bufFraction = totalMs > 0
              ? (widget.bufferNotifier.value.inMilliseconds / totalMs)
                    .clamp(0.0, 1.0)
              : 0.0;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _fmt(posDur),
                      style: VixoTypography.caption.copyWith(
                        color: VixoColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '-${_fmt(remDur)}',
                      style: VixoTypography.caption.copyWith(
                        color: Colors.white.withValues(alpha: 0.80),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 12,
                  ),
                  activeTrackColor: VixoColors.accent,
                  inactiveTrackColor: Colors.white.withValues(alpha: 0.24),
                  secondaryActiveTrackColor: Colors.white.withValues(alpha: 0.42),
                  thumbColor: VixoColors.accent,
                ),
                child: Slider(
                  value: totalMs > 0 ? posMs : 0,
                  secondaryTrackValue: totalMs > 0 ? totalMs * bufFraction : 0,
                  min: 0,
                  max: totalMs > 0 ? totalMs : 1,
                  onChangeStart: (v) {
                    widget.onSeekStart();
                    setState(() {
                      _dragging = true;
                      _dragMs = v;
                    });
                  },
                  onChanged: (v) => setState(() => _dragMs = v),
                  onChangeEnd: (v) {
                    setState(() => _dragging = false);
                    widget.onSeekEnd(Duration(milliseconds: v.round()));
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CircleActionButton extends StatefulWidget {
  const _CircleActionButton({
    required this.onTap,
    required this.child,
    this.size = 42,
  });

  final VoidCallback onTap;
  final Widget child;
  final double size;

  @override
  State<_CircleActionButton> createState() => _CircleActionButtonState();
}

class _CircleActionButtonState extends State<_CircleActionButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bg = _pressed
        ? const Color(0xFF303036).withValues(alpha: 0.90)
        : (_hovered
              ? const Color(0xFF26262B).withValues(alpha: 0.84)
              : VixoColors.surfaceElevated.withValues(alpha: 0.72));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 110),
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Center(child: widget.child),
          ),
        ),
      ),
    );
  }
}

class _GlassPillButton extends StatefulWidget {
  const _GlassPillButton({
    required this.label,
    required this.onTap,
    this.iconAsset,
  });

  final String label;
  final VoidCallback onTap;
  final String? iconAsset;

  @override
  State<_GlassPillButton> createState() => _GlassPillButtonState();
}

class _GlassPillButtonState extends State<_GlassPillButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bg = _pressed
        ? const Color(0xFF303036).withValues(alpha: 0.90)
        : (_hovered
              ? const Color(0xFF26262B).withValues(alpha: 0.84)
              : VixoColors.surfaceElevated.withValues(alpha: 0.72));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 110),
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(VixoSpacing.radiusPill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.iconAsset != null) ...[
                  VixoIcon(
                    widget.iconAsset!,
                    size: 17,
                    color: VixoColors.textPrimary,
                  ),
                  const SizedBox(width: 8),
                ],
                Text(
                  widget.label,
                  style: VixoTypography.bodySmall.copyWith(
                    color: VixoColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SkipTenButton extends StatefulWidget {
  const _SkipTenButton({
    required this.forward,
    required this.onTap,
  });

  final bool forward;
  final VoidCallback onTap;

  @override
  State<_SkipTenButton> createState() => _SkipTenButtonState();
}

class _SkipTenButtonState extends State<_SkipTenButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: AnimatedScale(
            scale: _pressed ? 0.88 : 1.0,
            duration: const Duration(milliseconds: 100),
            child: SizedBox(
              width: 36,
              height: 36,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  VixoIcon(
                    widget.forward ? VixoIcons.forward : VixoIcons.rewind,
                    size: 36,
                    color: Colors.white,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '10',
                      style: VixoTypography.caption.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BorderlessPlayPause extends StatefulWidget {
  const _BorderlessPlayPause({required this.playing, required this.onTap});

  final bool playing;
  final VoidCallback onTap;

  @override
  State<_BorderlessPlayPause> createState() => _BorderlessPlayPauseState();
}

class _BorderlessPlayPauseState extends State<_BorderlessPlayPause> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: AnimatedScale(
            scale: _pressed ? 0.88 : 1.0,
            duration: const Duration(milliseconds: 100),
            child: VixoIcon(
              widget.playing ? VixoIcons.pause : VixoIcons.play,
              size: 36,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetOptionRow extends StatelessWidget {
  const _SheetOptionRow({
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFF26262B)
                : const Color(0xFF1A1A1E),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: VixoTypography.body.copyWith(
                        color: VixoColors.textPrimary,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: VixoTypography.caption.copyWith(
                          color: VixoColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (selected)
                const VixoIcon(
                  VixoIcons.check,
                  size: 18,
                  color: VixoColors.accent,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
