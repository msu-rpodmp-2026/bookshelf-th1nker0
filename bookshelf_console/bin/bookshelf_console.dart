import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:bookshelf_console/models/reading_status.dart';
import 'package:bookshelf_console/models/book.dart';
import 'package:bookshelf_console/models/paper_book.dart';
import 'package:bookshelf_console/models/ebook.dart';
import 'package:bookshelf_console/models/audiobook.dart';
import 'package:bookshelf_console/models/library.dart';
import 'package:bookshelf_console/models/library_event.dart';
import 'package:bookshelf_console/models/library_storage.dart';
import 'package:bookshelf_console/services/open_library_service.dart';

void main(List<String> args) async {
  if (args.contains('--help')) {
    print('Использование: dart run bin/bookshelf_console.dart [путь] [флаги]');
    print('Флаги:');
    print('  --help        Показать эту справку');
    print('  --stats       Вывести статистику и выйти');
    print('  --export-csv  Экспортировать каталог в CSV');
    print('  --import-csv  Импортировать каталог из CSV');
    return;
  }

  // Определяем папку для данных (по умолчанию 'data')
  String directory = 'data';
  if (args.isNotEmpty && !args.first.startsWith('--')) {
    directory = args.first;
  }

  final lib = Library<Book>.instance();
  final storage = LibraryStorage(directory);

  // Загружаем книги
  try {
    final fileExists = await storage.exists();
    final loadedBooks = await storage.load();

    if (!fileExists) {
      print('Файл каталога не найден. Загружаем тестовые данные...');
      _seedLibrary(lib);
    } else {
      for (final b in loadedBooks) {
        lib.add(b);
      }
      print('Загружено ${lib.count} книг из файла.');
    }
  } on FileSystemException catch (e) {
    print('Ошибка файловой системы: ${e.message}');
  } finally {
    print('Загрузка завершена.');
  }

  // Обработка флагов командной строки
  if (args.contains('--stats')) {
    _printStatistics(lib.items);
    return;
  }
  if (args.contains('--export-csv')) {
    await storage.exportCsv(lib.items);
    print('Экспорт в CSV завершен.');
    return;
  }
  if (args.contains('--import-csv')) {
    try {
      final imported = await storage.importCsv();
      for (final b in imported) {
        lib.add(b);
      }
      await storage.save(lib.items);
      print('Импорт завершен. Добавлено книг: ${imported.length}');
    } on LibraryFormatException catch (e) {
      print(e.toString());
    }
    return;
  }

  final counter = _makeCounter();
  var running = true;

  while (running) {
    _printMenu();
    stdout.write('> ');
    final input = stdin.readLineSync(encoding: utf8);
    if (input == null) {
      print('\nВвод закрыт (EOF). Завершение работы...');
      break; // Выходим из цикла
    }
    final command = input.trim();
    counter();

    switch (command) {
      case '1':
        _printAll(lib.items);
        break;
      case '2':
        stdout.write('Введите запрос (автор/название/жанр): ');
        final q = stdin.readLineSync(encoding: utf8) ?? '';
        final found = lib.search(q).toList();
        _printAll(found);
        break;
      case '3':
        _printStatistics(lib.items);
        break;
      case '4':
        _demoSpecialMethods(lib);
        break;
      case '5':
        _demoAdvanced(lib);
        break;
      case '6': // ЭКСПОРТ В CSV
        await storage.exportCsv(lib.items);
        print('Каталог успешно экспортирован в CSV.');
        break;
      case '7': // ИМПОРТ ИЗ CSV
        try {
          final imported = await storage.importCsv();
          for (final b in imported) {
            lib.add(b);
          }
          await storage.save(lib.items);
          print('Импортировано книг: ${imported.length}');
        } catch (e) {
          print('Ошибка импорта: $e');
        }
        break;
      case '8': // РЕЗЕРВНАЯ КОПИЯ
        final success = await storage.backup();
        if (success) {
          print('Резервная копия успешно создана.');
        } else {
          print('Не удалось создать копию: файл library.json не найден.');
        }
        break;
      case '9':
        await _searchInOpenLibrary(storage, lib);
        break;
      case '0':
        running = false;
        await storage.save(lib.items);
        print('Работа завершена. Сохранено ${lib.count} записей.');
        break;
      default:
        print('Неизвестная команда.');
    }
  }
}

void _printMenu() {
  print('\n=== Меню BookShelf (ООП + Файлы) ===');
  print('1 - Показать весь каталог');
  print('2 - Поиск (автор/название/жанр)');
  print('3 - Статистика');
  print('4 - Демо: ==, hashCode, sort, Set');
  print('5 - Демо: события, operator +');
  print('6 - Экспорт в CSV');
  print('7 - Импорт из CSV');
  print('8 - Резервная копия');
  print('9 - Поиск в Open Library');
  print('0 - Выход');
}

void _printAll(List<Book> books) {
  if (books.isEmpty) {
    print('Ничего не найдено.');
    return;
  }
  for (int i = 0; i < books.length; i++) {
    final b = books[i];
    final mark = b.status.isDone ? '[V]' : '[ ]';
    print('${i + 1}. $mark ${b.describe()}');
    if (b is PaperBook) {
      print('   [На полке: ${b.shelf}]');
    }
    if (b is AudioBook) {
      print('   [Слушать: ${b.readingHours.toStringAsFixed(1)} ч.]');
    }
  }
}

void _printStatistics(List<Book> books) {
  if (books.isEmpty) {
    print('Каталог пуст.');
    return;
  }
  final total = books.length;
  final readCount = books.where((b) => b.status.isDone).length;
  final totalPages = books.fold<int>(0, (sum, b) => sum + b.pages);

  print('--- Статистика ---');
  print('Всего книг: $total (прочитано: $readCount)');
  print('Среднее страниц: ${(totalPages / total).toStringAsFixed(1)}');
  print('Жанры: ${Library<Book>.instance().countByGenre()}');
}

void _demoSpecialMethods(Library<Book> lib) {
  print('\n--- Демонстрация ==, hashCode, sort, Set ---');
  final a = lib.items.first;
  final b = a.copyWith();

  print('a == b: ${a == b} (должно быть true)');
  print('hash a: ${a.hashCode}');
  print('hash b: ${b.hashCode}');

  final set = {a, b};
  print('Размер Set: ${set.length} (должно быть 1, так как они равны)');

  final sorted = List<Book>.from(lib.items)..sort();
  print('Отсортировано по названию:');
  for (final x in sorted) {
    print('  - ${x.title}');
  }
}

void _demoAdvanced(Library<Book> lib) {
  print('\n--- Демо повышенного уровня ---');
  final tempBook = Book(title: '1984', author: 'Дж. Оруэлл', year: 1949);

  print('Отправка событий:');
  lib.handleEvent(BookAdded(tempBook));
  lib.handleEvent(BookRated(tempBook, 5.0));
  lib.handleEvent(BookRemoved(tempBook));

  print('\nОбъединение библиотек (operator +):');
  final other = Library.create<Book>()
    ..add(Book(title: '451°F', author: 'Р. Брэдбери', year: 1953));
  final merged = lib + other;
  print('Размер объединенной библиотеки: ${merged.count}');
}

Function _makeCounter() {
  int count = 0;
  return () {
    count++;
    return count;
  };
}

void _seedLibrary(Library<Book> lib) {
  lib.add(
    PaperBook(
      title: 'Норвежский лес',
      author: 'Х. Мураками',
      year: 1987,
      pages: 416,
      genres: {'роман'},
      status: ReadingStatus.finished,
      shelf: 'A-1',
    ),
  );
  lib.add(
    PaperBook(
      title: 'Кафка на пляже',
      author: 'Х. Мураками',
      year: 2002,
      pages: 656,
      genres: {'роман'},
      status: ReadingStatus.finished,
      shelf: 'A-2',
    ),
  );
  lib.add(
    EBook(
      title: 'Основы Dart',
      author: 'С. А. Чернышев',
      year: 2024,
      pages: 521,
      genres: {'учебник'},
      status: ReadingStatus.finished,
      format: 'pdf',
      sizeMb: 12.4,
    ),
  );
  lib.add(
    AudioBook(
      title: 'Дюна',
      author: 'Ф. Герберт',
      year: 1965,
      pages: 688,
      genres: {'фантастика'},
      status: ReadingStatus.reading,
      duration: const Duration(minutes: 720),
      narrator: 'И. Иванов',
    ),
  );
}

Future<void> _searchInOpenLibrary(
  LibraryStorage storage,
  Library<Book> lib,
) async {
  stdout.write('Введите запрос для поиска в Open Library: ');
  final query = stdin.readLineSync(encoding: utf8)?.trim() ?? '';
  if (query.isEmpty) return;

  final service = OpenLibraryService();
  var isLoading = true;

  // Индикатор ожидания
  final spinner = () async {
    while (isLoading) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (isLoading) stdout.write('.');
    }
  }();

  try {
    final found = await service.search(query);
    isLoading = false;
    await spinner;
    stdout.write('\n');

    if (found.isEmpty) {
      print('Ничего не найдено.');
      return;
    }
    print('Найдено ${found.length} книг:');
    for (var i = 0; i < found.length; i++) {
      final b = found[i];
      print('${i + 1}. ${b.title} - ${b.author} (${b.year})');
    }
    stdout.write('Введите номер для добавления (0 - отмена): ');
    final numStr = stdin.readLineSync(encoding: utf8)?.trim() ?? '0';
    final idx = int.tryParse(numStr) ?? 0;
    if (idx == 0) {
      print('Отменено.');
      return;
    }
    if (idx < 1 || idx > found.length) {
      print('Неверный номер.');
      return;
    }
    final chosen = found[idx - 1];
    lib.add(chosen);
    await storage.save(lib.items);
    print('Книга «${chosen.title}» добавлена в каталог и сохранена.');
  } on SocketException {
    isLoading = false;
    await spinner;
    stdout.write('\n');
    print('Нет соединения с сетью. Работаем с локальным каталогом.');
  } on TimeoutException {
    isLoading = false;
    await spinner;
    stdout.write('\n');
    print('Сервис не ответил за 10 секунд. Повторите попытку позже.');
  } on FormatException {
    isLoading = false;
    await spinner;
    stdout.write('\n');
    print('Сервис вернул данные в неожиданном формате.');
  } on HttpException catch (e) {
    isLoading = false;
    await spinner;
    stdout.write('\n');
    print('Ошибка сервиса: ${e.message}');
  } finally {
    service.dispose();
  }
}
