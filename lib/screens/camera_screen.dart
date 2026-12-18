// The app's own camera: a live view of the back camera, a torch, and a hint when the scene is too
// dark to read the cards. Pops with the JPEG bytes of the photo, or null when the player closes it.
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../light.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';

/// Time between two brightness reads of the live view.
const Duration _lightEvery = Duration(milliseconds: 300);

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? _camera;
  Object? _error;
  bool _torch = false;
  bool _dark = false;
  bool _saving = false;

  /// True while [_open] runs: the permission dialog pauses and resumes the app meanwhile.
  bool _opening = false;
  DateTime _lastLight = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    super.dispose();
  }

  /// The camera is released while the app is in the background and opened again on return.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final camera = _camera;
    if (state == AppLifecycleState.inactive) {
      if (camera == null || !camera.value.isInitialized) return;
      setState(() {
        _camera = null;
        _torch = false;
        _dark = false;
      });
      camera.dispose();
    } else if (state == AppLifecycleState.resumed && camera == null) {
      _open();
    }
  }

  Future<void> _open() async {
    if (_opening) return;
    _opening = true;
    final CameraController camera;
    try {
      final back = (await availableCameras()).firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      camera = CameraController(
        back,
        ResolutionPreset.max,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      await camera.initialize();
    } catch (error) {
      _opening = false;
      if (mounted) setState(() => _error = error);
      return;
    }
    _opening = false;
    if (!mounted) {
      camera.dispose();
      return;
    }
    await camera.startImageStream(_onFrame);
    setState(() {
      _camera = camera;
      _error = null;
    });
  }

  void _onFrame(CameraImage frame) {
    final now = DateTime.now();
    if (now.difference(_lastLight) < _lightEvery) return;
    _lastLight = now;
    final y = frame.planes.first;
    final dark =
        lightOf(
          faceLumaOfPlane(y.bytes, frame.width, frame.height, y.bytesPerRow),
        ) ==
        Light.dark;
    if (mounted && dark != _dark) setState(() => _dark = dark);
  }

  Future<void> _setTorch(bool on) async {
    final camera = _camera!;
    HapticFeedback.selectionClick();
    await camera.setFlashMode(on ? FlashMode.torch : FlashMode.off);
    if (mounted) setState(() => _torch = on);
  }

  Future<void> _shoot() async {
    final camera = _camera!;
    HapticFeedback.mediumImpact();
    setState(() => _saving = true);
    final Uint8List bytes;
    try {
      final file = await camera.takePicture();
      bytes = await file.readAsBytes();
      await File(file.path).delete();
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error;
        });
      }
      return;
    }
    if (_torch) await camera.setFlashMode(FlashMode.off);
    if (mounted) Navigator.of(context).pop(bytes);
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    final padding = MediaQuery.paddingOf(context);
    final still = MediaQuery.disableAnimationsOf(context);
    final ready = camera != null && !_saving;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF000000),
        body: Stack(
          children: [
            Positioned.fill(
              child: Center(
                child: _error != null
                    ? _CameraError(error: _error!)
                    : camera == null
                    ? const Spin(
                        child: Icon24(
                          AppIcon.arc,
                          size: 30,
                          color: Accent.barIcon,
                        ),
                      )
                    : AnimatedOpacity(
                        opacity: _saving ? 0.4 : 1,
                        duration: still ? Duration.zero : Motion.fast,
                        child: CameraPreview(camera),
                      ),
              ),
            ),
            Positioned(
              left: 16,
              top: padding.top + 12,
              child: CircleButton(
                icon: AppIcon.close,
                label: 'Close camera',
                onTap: () => Navigator.of(context).pop(),
                size: 44,
                background: const Color(0xCC262626),
                color: const Color(0xFFF4F4F2),
              ),
            ),
            Positioned(
              left: 72,
              right: 72,
              top: padding.top + 12,
              child: _DarkHint(
                visible: _dark && !_torch && ready,
                onTap: () => _setTorch(true),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: padding.bottom + 28,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  CircleButton(
                    icon: _torch ? AppIcon.flash : AppIcon.flashOff,
                    label: _torch ? 'Turn the light off' : 'Turn the light on',
                    onTap: ready ? () => _setTorch(!_torch) : null,
                    size: 56,
                    background: _torch ? Accent.lime : const Color(0xCC262626),
                    color: _torch ? Accent.onAccent : const Color(0xFFF4F4F2),
                  ),
                  _Shutter(saving: _saving, onTap: ready ? _shoot : null),
                  const SizedBox(width: 56),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Too dark" with a tap that turns the torch on; slides in from the top.
class _DarkHint extends StatelessWidget {
  const _DarkHint({required this.visible, required this.onTap});

  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      ignoring: !visible,
      child: Center(
        child: AnimatedSlide(
          offset: visible ? Offset.zero : const Offset(0, -0.6),
          duration: still ? Duration.zero : Motion.sheet,
          curve: Motion.spring,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: still ? Duration.zero : Motion.fast,
            child: Semantics(
              liveRegion: true,
              child: Pressable(
                onTap: onTap,
                semanticLabel: 'Too dark. Turn the light on',
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Accent.lime,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon24(
                        AppIcon.flash,
                        size: 18,
                        color: Accent.onAccent,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Too dark: turn the light on',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.style(
                            14,
                            700,
                          ).copyWith(color: Accent.onAccent),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The round white shutter; spins while the photo is saved.
class _Shutter extends StatelessWidget {
  const _Shutter({required this.saving, required this.onTap});

  final bool saving;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: 'Take photo',
    child: Container(
      width: 78,
      height: 78,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFF4F4F2), width: 3),
      ),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0xFFF4F4F2),
        ),
        alignment: Alignment.center,
        child: saving
            ? const Spin(
                child: Icon24(AppIcon.arc, size: 26, color: Accent.onAccent),
              )
            : null,
      ),
    ),
  );
}

/// Why the camera could not open.
class _CameraError extends StatelessWidget {
  const _CameraError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    final text = error is CameraException && error.code == 'CameraAccessDenied'
        ? 'Camera access is off. Allow it in Android Settings, Apps, One Glance.'
        : 'The camera could not open: $error';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppText.style(
          15,
          600,
          height: 1.4,
        ).copyWith(color: const Color(0xFFF4F4F2)),
      ),
    );
  }
}
