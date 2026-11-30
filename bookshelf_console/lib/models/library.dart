import 'library_item.dart';
import 'book.dart';
import 'library_event.dart';

class Library<T extends LibraryItem> {
  static final Library<Book> _instance = Library<Book>._internal();
  factory Library.instance() => _instance as Library<T>;
  Library._internal();

  static Library<T> create<T extends LibraryItem>() => Library<T>._internal();

  final List<T> _items = [];
  List<T> get items => List.unmodifiable(_items);
  int get count => _items.length;

  bool add(T item) {
    if (_items.contains(item)) return false;
    _items.add(item);
    return true;
  }

  bool remove(T item) => _items.remove(item);

  T? findByTitle(String title) {
    for (final it in _items) {
      if (it.title.toLowerCase() == title.toLowerCase()) return it;
    }
    return null;
  }

  Iterable<T> search(String query) =>
      _items.where((it) => it is Book && (it as Book).matches(query));
  Iterable<T> where(bool Function(T) test) => _items.where(test);

  Map<String, int> countByGenre() {
    final map = <String, int>{};
    for (final it in _items) {
      if (it is Book) {
        for (final g in it.genres) {
          map[g] = (map[g] ?? 0) + 1;
        }
      }
    }
    return map;
  }

  Library<T> operator +(Library<T> other) {
    final result = Library.create<T>();
    for (final it in _items) {
      result.add(it);
    }
    for (final it in other._items) {
      result.add(it);
    }
    return result;
  }

  void handleEvent(LibraryEvent event) {
    final message = switch (event) {
      BookAdded(:final book) => () {
        add(book as T);
        return 'Добавлена: ${book.title}';
      }(),
      BookRemoved(:final book) => () {
        remove(book as T);
        return 'Удалена: ${book.title}';
      }(),
      BookRated(:final book, :final rating) => () {
        book.rating = rating;
        return 'Оценка ${rating.toStringAsFixed(1)} для «${book.title}»';
      }(),
    };
    print(message);
  }
}
