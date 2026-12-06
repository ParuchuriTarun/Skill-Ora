import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/services/update_service.dart';
import '../app_theme.dart';
import 'clay_widgets.dart';
import 'progress_ring.dart';
import 'skill_ora_loader.dart';

/// Displays the centered Claymorphism pop-up when a newer GitHub Release is available.
Future<void> showAppUpdateDialog(
  BuildContext context, {
  required AppUpdateInfo info,
  required UpdateService updateService,
  required String currentVersionName,
}) async {
  await showClayPopupDialog<void>(
    context: context,
    barrierDismissible: !info.mandatory,
    backgroundColor: SkillOraColors.surface,
    builder: (ctx) => _UpdatePopupDialog(
      info: info,
      updateService: updateService,
      currentVersionName: currentVersionName,
    ),
  );
}

class _UpdatePopupDialog extends StatefulWidget {
  const _UpdatePopupDialog({
    required this.info,
    required this.updateService,
    required this.currentVersionName,
  });

  final AppUpdateInfo info;
  final UpdateService updateService;
  final String currentVersionName;

  @override
  State<_UpdatePopupDialog> createState() => _UpdatePopupDialogState();
}

class _UpdatePopupDialogState extends State<_UpdatePopupDialog>
    with WidgetsBindingObserver {
  bool _downloading = false;
  bool _needsPermission = false;
  int _percent = 0;
  String _statusText = '';
  String? _error;
  StreamSubscription<Map<dynamic, dynamic>>? _sub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _needsPermission &&
        !_downloading) {
      _checkPermissionAndResume();
    }
  }

  Future<void> _checkPermissionAndResume() async {
    final canInstall = await widget.updateService.native.canInstallPackages();
    if (!mounted || !canInstall) return;
    await _startUpdate();
  }

  Future<void> _startUpdate() async {
    HapticFeedback.lightImpact();
    setState(() {
      _error = null;
      _needsPermission = false;
    });

    final canInstall = await widget.updateService.native.canInstallPackages();
    if (!canInstall) {
      setState(() => _needsPermission = true);
      return;
    }

    setState(() {
      _downloading = true;
      _percent = 0;
      _statusText = 'Downloading update...';
    });

    _sub?.cancel();
    _sub = widget.updateService.native.updateProgressStream.listen((event) {
      if (!mounted) return;
      final status = event['status']?.toString() ?? '';
      if (status == 'downloading') {
        final pct = (event['percent'] as num?)?.toInt() ?? 0;
        final dl = (event['downloadedBytes'] as num?)?.toInt() ?? 0;
        final total = (event['totalBytes'] as num?)?.toInt() ?? 0;
        final dlMb = (dl / (1024 * 1024)).toStringAsFixed(1);
        final totalMb = total > 0
            ? ' / ${(total / (1024 * 1024)).toStringAsFixed(1)} MB'
            : ' MB';
        setState(() {
          _percent = pct;
          _statusText = 'Downloading $pct% ($dlMb$totalMb)';
        });
      } else if (status == 'installing') {
        setState(() {
          _percent = 100;
          _statusText = 'Opening installer...';
        });
      } else if (status == 'error') {
        setState(() {
          _downloading = false;
          _error = event['message']?.toString() ?? 'Update failed.';
        });
      }
    });

    try {
      await widget.updateService.native
          .downloadAndInstallUpdate(widget.info.apkUrl);
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        if (e.code == 'INSTALL_PERMISSION_REQUIRED') {
          _needsPermission = true;
        } else {
          _error = e.message ?? 'Could not start update.';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !widget.info.mandatory && !_downloading,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: clayBoxDecoration(radius: 16),
                  padding: const EdgeInsets.all(6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/images/logo.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'New Update Ready',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      StatusPill(
                        label:
                            'v${widget.currentVersionName} -> v${widget.info.versionName}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              constraints: const BoxConstraints(maxHeight: 190),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: SkillOraColors.clayCanvas,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: SkillOraColors.border),
              ),
              child: SingleChildScrollView(
                child: Text(
                  widget.info.releaseNotes,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: SkillOraColors.textPrimary,
                    height: 1.45,
                  ),
                ),
              ),
            ),
            if (_needsPermission) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SkillOraColors.primarySoft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SkillOraColors.primary),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Allow Skill Ora to install updates in Settings — the download will start automatically as soon as you return.',
                      style: TextStyle(fontSize: 12.5, height: 1.35),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => widget.updateService.native
                          .openInstallUnknownAppsSettings(),
                      icon: const Icon(Icons.settings_rounded, size: 17),
                      label: const Text('Allow Install Permission'),
                    ),
                  ],
                ),
              ),
            ],
            if (_downloading) ...[
              const SizedBox(height: 16),
              LinearProgressBar(value: _percent / 100.0, height: 8),
              const SizedBox(height: 8),
              Text(
                _statusText,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: SkillOraColors.textSecondary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: SkillOraColors.danger,
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                if (!widget.info.mandatory && !_downloading) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Later'),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _downloading ? null : _startUpdate,
                    icon: _downloading
                        ? const SkillOraLoader(size: 16, color: Colors.white)
                        : const Icon(Icons.system_update_rounded, size: 18),
                    label: Text(_downloading ? 'Updating...' : 'Update Now'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Automatic GitHub Releases update checker pop-up (no manual API URL or local APK needed).
Future<void> showUpdatesManagerSheet(
  BuildContext context, {
  required UpdateService updateService,
}) async {
  final installed = await updateService.getInstalledVersion();
  if (!context.mounted) return;

  String? statusMsg;
  bool checking = false;

  await showClayPopupDialog<void>(
    context: context,
    backgroundColor: SkillOraColors.surface,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'App Updates',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Installed: v${installed['versionName']} (Build ${installed['versionCode']})',
              style: const TextStyle(
                fontSize: 13,
                color: SkillOraColors.textSecondary,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            if (statusMsg != null) ...[
              const SizedBox(height: 12),
              Text(
                statusMsg!,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: SkillOraColors.primary,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: checking
                  ? null
                  : () async {
                      HapticFeedback.lightImpact();
                      setModalState(() {
                        checking = true;
                        statusMsg = 'Checking GitHub Releases...';
                      });
                      try {
                        final update = await updateService.checkForUpdate();
                        if (!ctx.mounted) return;
                        if (update != null) {
                          Navigator.pop(ctx);
                          if (context.mounted) {
                            await showAppUpdateDialog(
                              context,
                              info: update,
                              updateService: updateService,
                              currentVersionName:
                                  installed['versionName']?.toString() ??
                                      '1.0.0',
                            );
                          }
                        } else {
                          setModalState(() {
                            checking = false;
                            statusMsg = 'You are already on the latest version!';
                          });
                        }
                      } catch (e) {
                        if (!ctx.mounted) return;
                        setModalState(() {
                          checking = false;
                          statusMsg =
                              e.toString().replaceFirst('Exception: ', '');
                        });
                      }
                    },
              icon: checking
                  ? const SkillOraLoader(size: 16, color: Colors.white)
                  : const Icon(Icons.refresh_rounded, size: 18),
              label: Text(checking ? 'Checking...' : 'Check for Updates'),
            ),
          ],
        ),
      ),
    ),
  );
}
