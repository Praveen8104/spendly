import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/update/update_service.dart';

/// Shows the mandatory "Update available" sheet for [update]. It cannot be
/// dismissed (no skip, back is blocked); it auto-downloads the new APK in the
/// background and launches the installer when ready.
Future<void> showUpdateSheet(BuildContext context, UpdateInfo update) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (_) => _UpdateSheet(update: update),
  );
}

enum _Stage { downloading, ready, error }

class _UpdateSheet extends StatefulWidget {
  final UpdateInfo update;
  const _UpdateSheet({required this.update});

  @override
  State<_UpdateSheet> createState() => _UpdateSheetState();
}

class _UpdateSheetState extends State<_UpdateSheet> {
  final _service = UpdateService();
  _Stage _stage = _Stage.downloading;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    // Mandatory update → start pulling it down immediately, in the background.
    _download();
  }

  Future<void> _download() async {
    setState(() {
      _stage = _Stage.downloading;
      _progress = 0;
    });
    try {
      await _service.downloadAndInstall(
        widget.update,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      // Download finished + installer launched. Stay on "ready" so the user
      // can re-trigger Install if they dismissed the system installer.
      if (mounted) setState(() => _stage = _Stage.ready);
    } catch (_) {
      if (mounted) setState(() => _stage = _Stage.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.update;
    // Block the back button — the update is required.
    return PopScope(
      canPop: false,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.backgroundElevated,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.primaryGradient,
                  ),
                  child: const Icon(Icons.system_update_rounded,
                      color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Update required',
                          style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                      Text('Version ${u.version}',
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            if (u.notes.trim().isNotEmpty) ...[
              const SizedBox(height: 18),
              Text("What's new",
                  style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(u.notes,
                  style: TextStyle(
                      color: AppColors.textPrimary, fontSize: 14, height: 1.4)),
            ],
            const SizedBox(height: 24),
            switch (_stage) {
              _Stage.downloading => _DownloadProgress(progress: _progress),
              _Stage.ready => _PrimaryButton(
                  icon: Icons.install_mobile_rounded,
                  label: 'Install update',
                  onTap: _download,
                ),
              _Stage.error => Column(
                  children: [
                    Text('Download failed. Check your connection and retry.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppColors.expense, fontSize: 13)),
                    const SizedBox(height: 12),
                    _PrimaryButton(
                      icon: Icons.refresh_rounded,
                      label: 'Retry',
                      onTap: _download,
                    ),
                  ],
                ),
            },
          ],
        ),
      ),
    );
  }
}

class _DownloadProgress extends StatelessWidget {
  final double progress;
  const _DownloadProgress({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress == 0 ? null : progress,
            minHeight: 10,
            backgroundColor: AppColors.glassFill,
            valueColor: AlwaysStoppedAnimation(AppColors.primaryBright),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
              progress == 0
                  ? 'Downloading update…'
                  : 'Downloading ${(progress * 100).toStringAsFixed(0)}%',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _PrimaryButton(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
