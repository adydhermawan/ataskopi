import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/atas_ui.dart';
import '../data/app_updater.dart';

class UpdateState {
  const UpdateState({this.release, this.downloading = false, this.progress, this.message});

  final AppRelease? release;
  final bool downloading;
  final double? progress;
  final String? message;
}

class UpdateNotifier extends Notifier<UpdateState> {
  final _updater = AppUpdater();

  @override
  UpdateState build() {
    // Checks on start and each time the app comes back to the front.
    final lifecycle = AppLifecycleListener(onResume: check);
    ref.onDispose(lifecycle.dispose);
    Future.microtask(check);
    return const UpdateState();
  }

  /// A failed check is silent: the cashier can keep selling.
  Future<bool> check() async {
    if (state.downloading) return true;
    try {
      final release = await _updater.check();
      state = UpdateState(release: release);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> install() async {
    final release = state.release;
    if (release == null || state.downloading) return;
    state = UpdateState(release: release, downloading: true);
    try {
      final path = await _updater.download(
        release,
        (progress) => state = UpdateState(release: release, downloading: true, progress: progress),
      );
      final started = await _updater.install(path);
      state = UpdateState(
        release: release,
        message: started ? null : 'Izinkan pemasangan dari app ini, lalu tap Update lagi.',
      );
    } catch (error) {
      state = UpdateState(release: release, message: 'Update gagal: $error');
    }
  }
}

final updateProvider = NotifierProvider<UpdateNotifier, UpdateState>(UpdateNotifier.new);

/// Takes no space until a newer version exists.
class UpdateBanner extends ConsumerWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(updateProvider);
    final release = update.release;
    if (release == null) return const SizedBox.shrink();

    final percent = update.progress == null ? '' : ' ${(update.progress! * 100).round()}%';
    final text = update.downloading
        ? 'Mengunduh$percent'
        : update.message ?? 'Versi ${release.versionName} tersedia';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: Tone.blue.bg,
        borderRadius: BorderRadius.circular(AtasRadius.md),
        border: Border.all(color: Tone.blue.fg.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.download, size: 18, color: Tone.blue.fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: TextStyle(color: Tone.blue.fg, fontWeight: FontWeight.w700, fontSize: 13)),
          ),
          TextButton(
            onPressed: update.downloading ? null : ref.read(updateProvider.notifier).install,
            style: TextButton.styleFrom(foregroundColor: Tone.blue.fg),
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }
}
