import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'book.dart';

class LibraryStorage {
  final String directory;
  const LibraryStorage(this.directory);

  String get _jsonPath => p.join(directory, 'library.json');
  String get _csvPath => p.join(directory, 'library.csv');

  Future<bool> exists() async {
    return File(_jsonPath).exists();
  }

  // 1. Загрузка из JSON
  Future<List<Book>> load() async {
    final file = File(_jsonPath);
    if (!await file.exists()) {
      return []; // Если файла нет, возвращаем пустой список
    }

    try {
      final content = await file.readAsString();
      final List<dynamic> jsonList = jsonDecode(content);
      return jsonList
          .map((item) => Book.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      final backupPath = '$_jsonPath.bak';
      await file.rename(backupPath);
      stderr.writeln('Файл поврежден. Переименован в $backupPath');
      return [];
    }
  }

  // 2. Сохранение в JSON
  Future<void> save(List<Book> books) async {
    final dir = Directory(directory);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final tempFile = File('$_jsonPath.tmp');

    final jsonList = books.map((b) => b.toJson()).toList();
    final encoder = const JsonEncoder.withIndent('  ');
    final content = encoder.convert(jsonList);

    await tempFile.writeAsString(content);
    await tempFile.rename(_jsonPath);
  }

  // 3. Экспорт в CSV
  Future<void> exportCsv(List<Book> books) async {
    final dir = Directory(directory);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final lines = <String>['title;author;year;pages;genres;status'];
    for (final b in books) {
      final genres = b.genres.join(',');
      lines.add(
        '${b.title};${b.author};${b.year};${b.pages};$genres;${b.status.name}',
      );
    }
    await File(_csvPath).writeAsString(lines.join('\n'));
  }

  // 4. Импорт из CSV
  Future<List<Book>> importCsv() async {
    final file = File(_csvPath);
    if (!await file.exists()) {
      throw const FileSystemException('Файл CSV не найден');
    }

    final content = await file.readAsString();
    final lines = content
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .toList();
    if (lines.isEmpty) return [];

    final books = <Book>[];
    // Пропускаем первую строку (заголовок)
    for (var i = 1; i < lines.length; i++) {
      final parts = lines[i].split(';');
      if (parts.length < 6) {
        stderr.writeln('Пропущена строка ${i + 1} (неверное число полей)');
        continue;
      }
      books.add(
        Book(
          title: parts[0],
          author: parts[1],
          year: int.tryParse(parts[2]) ?? 0,
          pages: int.tryParse(parts[3]) ?? 0,
          genres: parts[4].split(',').toSet(),
        ),
      );
    }
    return books;
  }

  // 5. Резервная копия
  Future<bool> backup() async {
    final file = File(_jsonPath);
    if (!await file.exists()) return false;
    final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final backupPath = p.join(directory, 'library_backup_$timestamp.json');
    await file.copy(backupPath);
    return true;
  }
}

class LibraryFormatException implements Exception {
  final String message;
  final int line;
  LibraryFormatException(this.message, this.line);

  @override
  String toString() => 'Ошибка в строке $line: $message';
}
