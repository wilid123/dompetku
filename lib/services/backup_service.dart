import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../app/app_state.dart';
import '../data/database.dart';
import '../data/repository.dart';
import '../data/web_store.dart';
import 'file_saver.dart';

class BackupService {
  static String _stamp() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  static Future<void> exportBackup() async {
    final archive = Archive();
    if (kIsWeb) {
      final jsonBytes = utf8.encode(WebStore.instance.exportJson());
      archive.addFile(
          ArchiveFile('dompetku_web.json', jsonBytes.length, jsonBytes));
    } else {
      final dbPath = await AppDatabase.instance.path;
      final dbFile = File(dbPath);
      if (await dbFile.exists()) {
        final b = await dbFile.readAsBytes();
        archive.addFile(ArchiveFile('dompetku.db', b.length, b));
      }
      final receipts = await Repository.receiptsDir();
      if (await receipts.exists()) {
        for (final entity in receipts.listSync()) {
          if (entity is File) {
            final b = await entity.readAsBytes();
            archive.addFile(ArchiveFile(
                'bukti/${p.basename(entity.path)}', b.length, b));
          }
        }
      }
    }

    final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive) ?? const []);
    await saveOrShareBytes(
      bytes: zipBytes,
      filename: 'Dompetku_Backup_${_stamp()}.zip',
      mimeType: 'application/zip',
      subject: 'Backup Dompetku',
    );
  }

  static Future<bool> restoreFromZip() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    if (picked.isEmpty) return false;

    final bytes = await picked.single.xFile.readAsBytes();

    final archive = ZipDecoder().decodeBytes(bytes);

    if (kIsWeb) {
      final entry = archive.files.where((f) => f.name == 'dompetku_web.json');
      if (entry.isEmpty) {
        throw const FormatException(
            'File ZIP tidak berisi backup web Dompetku.');
      }
      final jsonStr = utf8.decode(entry.first.content as List<int>);
      await WebStore.instance.importJson(jsonStr);
      AppState.instance.dataChanged();
      return true;
    }

    final dbFileEntry = archive.files.where((f) => f.name == 'dompetku.db');
    if (dbFileEntry.isEmpty) {
      throw const FormatException('File ZIP tidak berisi database Dompetku.');
    }

    await AppDatabase.instance.close();
    final dbPath = await AppDatabase.instance.path;
    await File(dbPath).writeAsBytes(dbFileEntry.first.content as List<int>);

    final receipts = await Repository.receiptsDir();
    for (final f in archive.files) {
      if (f.isFile && f.name.startsWith('bukti/')) {
        final name = p.basename(f.name);
        await File(p.join(receipts.path, name))
            .writeAsBytes(f.content as List<int>);
      }
    }

    AppState.instance.dataChanged();
    return true;
  }
}
