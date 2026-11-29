import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:communex/core/models/call_model.dart';
import 'package:communex/core/providers/call_provider.dart';
import 'package:communex/core/widgets/glass_container.dart';
import 'package:communex/core/widgets/glass_press_scale.dart';
import 'package:communex/core/widgets/liquid_background.dart';
import 'package:communex/core/widgets/user_avatar.dart';

class CallScreen extends ConsumerStatefulWidget {
  final String callId;
  final String peerName;
  final String? peerPhotoUrl;
  final CallType callType;

  const CallScreen({
    super.key,
    required this.callId,
    required this.peerName,
    this.peerPhotoUrl,
    required this.callType,
  });

  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen> {
  RtcEngine? _engine;
  int? _remoteUid;
  bool _localJoined = false;
  bool _isMuted = false;
  bool _isSpeakerOn = true;
  bool _isCameraOff = false;
  String? _error;

  Timer? _durationTimer;
  int _elapsedSeconds = 0;
  StreamSubscription<CallModel?>? _callSub;

  bool get _isVideo => widget.callType == CallType.video;

  @override
  void initState() {
    super.initState();
    _initCall();
    _listenToCallStatus();
  }

  void _listenToCallStatus() {
    _callSub =
        ref.read(callServiceProvider).watchCall(widget.callId).listen((call) {
      if (call == null) return;
      if (call.status == CallStatus.declined ||
          call.status == CallStatus.ended) {
        if (mounted) Navigator.of(context).pop();
      }
    });
  }

  Future<void> _initCall() async {
    final appId = dotenv.env['AGORA_APP_ID']?.trim() ?? '';
    if (appId.isEmpty || appId == 'your_agora_app_id_here') {
      setState(() {
        _error = 'AGORA_APP_ID is not configured in .env';
      });
      return;
    }

    final permissions = <Permission>[
      Permission.microphone,
      if (_isVideo) Permission.camera,
    ];
    await permissions.request();

    final engine = createAgoraRtcEngine();
    _engine = engine;

    await engine.initialize(RtcEngineContext(
      appId: appId,
      channelProfile: ChannelProfileType.channelProfileCommunication,
    ));

    engine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          if (mounted) {
            setState(() => _localJoined = true);
            _startTimer();
          }
        },
        onUserJoined: (connection, remoteUid, elapsed) {
          if (mounted) {
            setState(() => _remoteUid = remoteUid);
          }
        },
        onUserOffline: (connection, remoteUid, reason) {
          if (mounted) {
            setState(() => _remoteUid = null);
          }
        },
      ),
    );

    if (_isVideo) {
      await engine.enableVideo();
      await engine.startPreview();
    } else {
      await engine.enableAudio();
    }

    await engine.setEnableSpeakerphone(_isSpeakerOn);

    await engine.joinChannel(
      token: '',
      channelId: widget.callId,
      uid: 0,
      options: ChannelMediaOptions(
        publishCameraTrack: _isVideo,
        publishMicrophoneTrack: true,
        autoSubscribeAudio: true,
        autoSubscribeVideo: _isVideo,
      ),
    );
  }

  void _startTimer() {
    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds++);
    });
  }

  String _formatDuration(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _toggleMute() async {
    setState(() => _isMuted = !_isMuted);
    await _engine?.muteLocalAudioStream(_isMuted);
  }

  Future<void> _toggleSpeaker() async {
    setState(() => _isSpeakerOn = !_isSpeakerOn);
    await _engine?.setEnableSpeakerphone(_isSpeakerOn);
  }

  Future<void> _toggleCamera() async {
    setState(() => _isCameraOff = !_isCameraOff);
    await _engine?.muteLocalVideoStream(_isCameraOff);
  }

  Future<void> _switchCamera() async {
    await _engine?.switchCamera();
  }

  Future<void> _endCall() async {
    await ref.read(callServiceProvider).endCall(widget.callId);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    _callSub?.cancel();
    _engine?.leaveChannel();
    _engine?.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: LiquidBackground(
        child: Stack(
          children: [
            // Remote video or voice-call backdrop
            if (_isVideo && _remoteUid != null && _engine != null)
              Positioned.fill(
                child: AgoraVideoView(
                  controller: VideoViewController.remote(
                    rtcEngine: _engine!,
                    canvas: VideoCanvas(uid: _remoteUid),
                    connection: RtcConnection(channelId: widget.callId),
                  ),
                ),
              )
            else
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    UserAvatar(
                      displayName: widget.peerName,
                      photoUrl: widget.peerPhotoUrl,
                      radius: 56,
                      isOnline: _remoteUid != null,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      widget.peerName,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _error ??
                          (_remoteUid != null
                              ? _formatDuration(_elapsedSeconds)
                              : (_localJoined ? 'Ringing...' : 'Connecting...')),
                      style: TextStyle(
                        fontSize: 15,
                        color: _error != null
                            ? Colors.redAccent
                            : colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),

            // Top floating glass status pill
            Positioned(
              top: MediaQuery.of(context).padding.top + 12,
              left: 16,
              right: _isVideo ? 136 : 16,
              child: Align(
                alignment: Alignment.centerLeft,
                child: GlassContainer(
                  borderRadius: 22,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isVideo ? Icons.videocam_rounded : Icons.call_rounded,
                        size: 18,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _remoteUid != null
                              ? '${widget.peerName} • ${_formatDuration(_elapsedSeconds)}'
                              : widget.peerName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Floating local PiP video preview
            if (_isVideo && _localJoined && !_isCameraOff && _engine != null)
              Positioned(
                top: MediaQuery.of(context).padding.top + 12,
                right: 16,
                child: GlassContainer(
                  borderRadius: 18,
                  padding: const EdgeInsets.all(3),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: SizedBox(
                      width: 104,
                      height: 148,
                      child: AgoraVideoView(
                        controller: VideoViewController(
                          rtcEngine: _engine!,
                          canvas: const VideoCanvas(uid: 0),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // Bottom floating Liquid Glass control dock
            Positioned(
              left: 20,
              right: 20,
              bottom: MediaQuery.of(context).padding.bottom + 20,
              child: GlassContainer(
                borderRadius: 32,
                blur: 24,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _CallControlButton(
                      icon: _isMuted
                          ? Icons.mic_off_rounded
                          : Icons.mic_rounded,
                      active: _isMuted,
                      onTap: _toggleMute,
                    ),
                    _CallControlButton(
                      icon: _isSpeakerOn
                          ? Icons.volume_up_rounded
                          : Icons.hearing_rounded,
                      active: _isSpeakerOn,
                      onTap: _toggleSpeaker,
                    ),
                    if (_isVideo) ...[
                      _CallControlButton(
                        icon: _isCameraOff
                            ? Icons.videocam_off_rounded
                            : Icons.videocam_rounded,
                        active: _isCameraOff,
                        onTap: _toggleCamera,
                      ),
                      _CallControlButton(
                        icon: Icons.cameraswitch_rounded,
                        onTap: _switchCamera,
                      ),
                    ],
                    GlassPressScale(
                      onTap: _endCall,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: const BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.call_end_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CallControlButton extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _CallControlButton({
    required this.icon,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return GlassPressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active
              ? colorScheme.primary.withValues(alpha: 0.25)
              : colorScheme.onSurface.withValues(alpha: 0.08),
        ),
        child: Icon(
          icon,
          size: 22,
          color: active ? colorScheme.primary : colorScheme.onSurface,
        ),
      ),
    );
  }
}
