import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Abstraction over the JSON file backing the store, so tests can inject an
/// in-memory implementation.
abstract interface class StorePersistence {
  Future<Map<String, dynamic>?> read();
  Future<void> write(Map<String, dynamic> data);
}

class FileStorePersistence implements StorePersistence {
  FileStorePersistence._(this._file);

  final File _file;

  static Future<FileStorePersistence> create() async {
    final directory = await getApplicationDocumentsDirectory();
    return FileStorePersistence._(File('${directory.path}/spendly.json'));
  }

  @override
  Future<Map<String, dynamic>?> read() async {
    if (!_file.existsSync()) return null;
    try {
      final decoded = jsonDecode(await _file.readAsString());
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      // Corrupt file: treat as empty rather than crashing.
      return null;
    }
  }

  @override
  Future<void> write(Map<String, dynamic> data) async {
    await _file.writeAsString(jsonEncode(data), flush: true);
  }
}

class MemoryStorePersistence implements StorePersistence {
  Map<String, dynamic>? _data;

  @override
  Future<Map<String, dynamic>?> read() async => _data;

  @override
  Future<void> write(Map<String, dynamic> data) async => _data = data;
}