// The first open: the card models are downloaded once, then loaded, then Home takes over.
import 'package:material_ui/material_ui.dart';

import '../detector.dart';
import '../model_store.dart';
import '../theme.dart';
import '../wavy_bar.dart';
import '../widgets.dart';

class DownloadScreen extends StatefulWidget {
  const DownloadScreen({
    super.key,
    required this.models,
    required this.onReady,
  });

  final ModelStore models;
  final void Function(BuildContext context, Detector detector) onReady;

  @override
  State<DownloadScreen> createState() => _DownloadScreenState();
}

class _DownloadScreenState extends State<DownloadScreen> {
  bool _busy = false;
  int _received = 0;

  /// Set once the download is done, while the models compile.
  bool _settingUp = false;
  String? _error;

  Future<void> _start() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.models.download((received) {
        // A redraw per network chunk would be too many; one per 0.1 MB is enough.
        if (mounted && received ~/ 100000 != _received ~/ 100000) {
          setState(() => _received = received);
        }
      });
    } catch (error) {
      _fail('Download failed. Check your internet and try again.\n$error');
      return;
    }
    if (!mounted) return;
    setState(() => _settingUp = true);
    final Detector detector;
    try {
      detector = await Detector.load(widget.models);
    } catch (error) {
      _fail('The card model could not start on this phone: $error');
      return;
    }
    if (mounted) widget.onReady(context, detector);
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _settingUp = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final total = widget.models.totalBytes;
    String mb(int bytes) => (bytes / 1000000).toStringAsFixed(0);
    final error = _error;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const AppLogo(size: 76),
                const SizedBox(height: 20),
                Text(
                  'One download to start',
                  textAlign: TextAlign.center,
                  style: AppText.pageTitle,
                ),
                const SizedBox(height: 8),
                Text(
                  'One Glance needs its card model (${mb(total)} MB). It is downloaded once, '
                  'then counting works with no internet.',
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: c.sub),
                ),
                const SizedBox(height: 24),
                if (_busy) ...[
                  Text(
                    '${_settingUp ? 100 : _received * 100 ~/ total}%',
                    style: AppText.heroTitle,
                  ),
                  const SizedBox(height: 10),
                  WavyBar(
                    value: _settingUp ? 1 : _received / total,
                    color: c.lavenderBar,
                    track: c.s2,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _settingUp
                        ? 'Setting up'
                        : '${mb(_received)} of ${mb(total)} MB',
                    style: AppText.metaStrong.copyWith(color: c.sub),
                  ),
                ] else ...[
                  if (error != null) ...[
                    Text(
                      error,
                      textAlign: TextAlign.center,
                      style: AppText.label.copyWith(color: c.red),
                    ),
                    const SizedBox(height: 16),
                  ],
                  BarButton(
                    label: error == null ? 'Download' : 'Try again',
                    icon: null,
                    spinning: false,
                    onTap: _start,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
