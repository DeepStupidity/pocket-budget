import 'package:flutter/services.dart';

import '../models/backup_data.dart';

/// Platform abstraction for saving and picking JSON backup files via Android's
/// Storage Access Framework (no storage or network permissions required).
abstract class BackupFileGateway {
  /// Opens the system file saver and writes [contents].
  ///
  /// Returns `true` if saved, or `false` if the user cancelled.
  /// Throws [BackupStorageException] if saving fails.
  Future<bool> saveBackupFile({
    required String suggestedFileName,
    required String contents,
  });

  /// Opens the system file picker (showing all files) and reads UTF-8 text.
  ///
  /// Returns `null` if the user cancelled.
  /// Throws [BackupStorageException] if reading fails.
  Future<String?> pickBackupFile();
}

/// Android SAF implementation backed by `MainActivity`'s background-threaded
/// `MethodChannel`.
class MethodChannelBackupFileGateway implements BackupFileGateway {
  const MethodChannelBackupFileGateway({
    MethodChannel? channel,
  }) : _channel = channel ?? _defaultChannel;

  static const MethodChannel _defaultChannel = MethodChannel(
    'com.raman.pocket_budget/backup_files',
  );

  final MethodChannel _channel;

  @override
  Future<bool> saveBackupFile({
    required String suggestedFileName,
    required String contents,
  }) async {
    try {
      final saved = await _channel.invokeMethod<bool>(
        'saveBackupFile',
        <String, Object?>{
          'fileName': suggestedFileName,
          'contents': contents,
        },
      );
      return saved == true;
    } on PlatformException catch (e) {
      throw BackupStorageException(
        e.message?.trim().isNotEmpty == true
            ? e.message!
            : 'Could not save backup file.',
      );
    } on MissingPluginException {
      throw const BackupStorageException(
        'Backup file saver is only available on Android.',
      );
    }
  }

  @override
  Future<String?> pickBackupFile() async {
    try {
      return await _channel.invokeMethod<String>('pickBackupFile');
    } on PlatformException catch (e) {
      throw BackupStorageException(
        e.message?.trim().isNotEmpty == true
            ? e.message!
            : 'Could not read the selected file.',
      );
    } on MissingPluginException {
      throw const BackupStorageException(
        'Backup file picker is only available on Android.',
      );
    }
  }
}
