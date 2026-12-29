import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/backup_service.dart';
import '../models/backup_data.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

String _expenseCountLabel(int count) =>
    count == 1 ? '1 expense' : '$count expenses';

void _showBackupSnackBar(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          message,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
}

Future<void> _showBackupErrorDialog(
  BuildContext context, {
  required String title,
  required String message,
}) {
  final tokens = PocketThemeTokens.of(context);
  final theme = Theme.of(context);

  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        key: const Key('backup_error_dialog'),
        backgroundColor: tokens.cardGradientTop,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        icon: Icon(
          Icons.error_outline_rounded,
          color: tokens.dangerColor,
          size: 28,
        ),
        title: Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ),
        actions: [
          FilledButton(
            key: const Key('backup_error_ok_button'),
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      );
    },
  );
}

/// Validates saved data, warns that the JSON file is unencrypted, and saves via
/// Android's system file saver.
///
/// Never exports a file that import would reject, and never shows a success
/// message if saving fails or is cancelled.
Future<void> runExportBackupFlow(
  BuildContext context, {
  required BackupService backupService,
}) async {
  final PreparedBackupExport prepared;
  try {
    prepared = backupService.prepareExport();
  } on BackupException catch (e) {
    if (!context.mounted) return;
    await _showBackupErrorDialog(
      context,
      title: 'Cannot export backup',
      message: e.message,
    );
    return;
  }

  if (!context.mounted) return;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      final colors = theme.colorScheme;
      final tokens = PocketThemeTokens.of(dialogContext);

      return AlertDialog(
        key: const Key('export_warning_dialog'),
        backgroundColor: tokens.cardGradientTop,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        icon: Icon(
          Icons.warning_amber_rounded,
          color: tokens.warningColor,
          size: 30,
        ),
        title: Text(
          'Export unencrypted backup?',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.warningColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: tokens.warningColor.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  'This backup file is not encrypted. Anyone who has the file can read your expenses, notes, and monthly budget amounts.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurface,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Includes ${_expenseCountLabel(prepared.expenseCount)}, your currency, and your monthly budget setting.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const Key('export_cancel_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('export_confirm_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Choose location'),
          ),
        ],
      );
    },
  );

  if (confirmed != true || !context.mounted) return;

  try {
    final saved = await backupService.savePreparedExport(prepared);
    if (!context.mounted) return;
    if (saved) {
      HapticFeedback.lightImpact();
      _showBackupSnackBar(
        context,
        'Backup saved (${_expenseCountLabel(prepared.expenseCount)})',
      );
    }
  } on BackupException catch (e) {
    if (!context.mounted) return;
    await _showBackupErrorDialog(
      context,
      title: 'Export failed',
      message: e.message,
    );
  } catch (_) {
    if (!context.mounted) return;
    await _showBackupErrorDialog(
      context,
      title: 'Export failed',
      message: 'Could not save the backup file. Please try again.',
    );
  }
}

/// Picks a backup file, validates the entire file before modifying anything,
/// previews its summary (respecting Privacy Eye), and replaces data only after
/// explicit user confirmation.
///
/// Returns `true` if a backup was successfully restored.
Future<bool> runImportBackupFlow(
  BuildContext context, {
  required BackupService backupService,
  required bool hideMoney,
  required bool isFreshInstall,
}) async {
  final BackupData? backup;
  try {
    backup = await backupService.pickAndValidateBackup();
  } on BackupException catch (e) {
    if (!context.mounted) return false;
    await _showBackupErrorDialog(
      context,
      title: 'Could not import backup',
      message: e.message,
    );
    return false;
  } catch (_) {
    if (!context.mounted) return false;
    await _showBackupErrorDialog(
      context,
      title: 'Could not import backup',
      message: 'The selected file could not be read as a Pocket Budget backup.',
    );
    return false;
  }

  if (backup == null || !context.mounted) return false;

  final budgetSummary = backup.monthlyBudgetMinor != null
      ? MoneyFormatter.formatDisplay(
          backup.monthlyBudgetMinor!,
          backup.currency,
          hideMoney: hideMoney,
        )
      : 'Not set';

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      final colors = theme.colorScheme;
      final tokens = PocketThemeTokens.of(dialogContext);

      return AlertDialog(
        key: const Key('import_confirm_dialog'),
        backgroundColor: tokens.cardGradientTop,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        icon: Icon(
          Icons.restore_rounded,
          color: colors.primary,
          size: 30,
        ),
        title: Text(
          isFreshInstall ? 'Restore from backup?' : 'Replace current data?',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.subtleSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: tokens.cardBorder),
                ),
                child: Column(
                  children: [
                    _PreviewRow(
                      label: 'Expenses',
                      value: _expenseCountLabel(backup!.expenseCount),
                    ),
                    const SizedBox(height: 8),
                    _PreviewRow(
                      label: 'Currency',
                      value: '${backup.currency.name} (${backup.currency.code})',
                    ),
                    const SizedBox(height: 8),
                    _PreviewRow(
                      label: 'Exported',
                      value: DateFormatter.shortDate(
                        backup.exportedAt.toLocal(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _PreviewRow(
                      label: 'Monthly budget',
                      value: budgetSummary,
                    ),
                  ],
                ),
              ),
              if (!isFreshInstall) ...[
                const SizedBox(height: 14),
                Text(
                  'Restoring will replace all current expenses and your monthly budget. Your existing data stays unchanged if anything fails.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const Key('import_cancel_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('import_confirm_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(isFreshInstall ? 'Restore backup' : 'Replace & restore'),
          ),
        ],
      );
    },
  );

  if (confirmed != true || !context.mounted) return false;

  try {
    await backupService.applyBackup(backup);
    if (!context.mounted) return true;
    HapticFeedback.lightImpact();
    _showBackupSnackBar(
      context,
      'Restored ${_expenseCountLabel(backup.expenseCount)}',
    );
    return true;
  } on BackupException catch (e) {
    if (!context.mounted) return false;
    await _showBackupErrorDialog(
      context,
      title: 'Restore failed',
      message: '${e.message} Your previous data was kept unchanged.',
    );
    return false;
  } catch (_) {
    if (!context.mounted) return false;
    await _showBackupErrorDialog(
      context,
      title: 'Restore failed',
      message:
          'Could not finish restoring the backup. Your previous data was kept unchanged.',
    );
    return false;
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTheme.tabularFigures(
              theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
