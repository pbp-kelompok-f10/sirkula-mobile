import 'package:flutter/material.dart';

import '../theme/sirkula_colors.dart';
import '../theme/sirkula_theme.dart';
import 'sirkula_button.dart';

/// Tampilan saat data sedang dimuat.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

/// Tampilan saat data gagal dimuat, dengan tombol "Coba lagi".
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return _Message(
      icon: Icons.cloud_off_outlined,
      message: message,
      action: onRetry == null
          ? null
          : SirkulaButton.secondary(
              label: 'Coba lagi',
              onPressed: onRetry,
              expand: false,
            ),
    );
  }
}

/// Tampilan saat data kosong.
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.message,
    this.icon = Icons.inventory_2_outlined,
    this.compact = false,
  });

  final String message;
  final IconData icon;

  /// True untuk bagian kecil di dalam halaman (tanpa ikon besar).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: SirkulaSpacing.lg),
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: SirkulaColors.textMuted),
        ),
      );
    }
    return _Message(icon: icon, message: message);
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.message, this.action});

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SirkulaSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: SirkulaColors.textMuted),
            const SizedBox(height: SirkulaSpacing.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: SirkulaColors.textMuted),
            ),
            if (action != null) ...[
              const SizedBox(height: SirkulaSpacing.lg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
