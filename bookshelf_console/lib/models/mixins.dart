import 'book.dart';

mixin Rateable {
  double _ratingSum = 0;
  int _votes = 0;

  double get averageRating => _votes == 0 ? 0 : _ratingSum / _votes;
  int get votesCount => _votes;

  void vote(double value) {
    if (value < 0 || value > 5) throw ArgumentError('Оценка 0..5');
    _ratingSum += value;
    _votes++;
  }
}

mixin Loggable {
  void log(String message) {
    print('[${DateTime.now().toIso8601String()}] $message');
  }
}

mixin Borrowable on Book {
  DateTime? _dueDate;
  bool get isBorrowed => _dueDate != null;

  void borrow(int days) {
    _dueDate = DateTime.now().add(Duration(days: days));
    print(
      'Книга «$title» выдана до ${_dueDate!.toIso8601String().substring(0, 10)}',
    );
  }

  void giveBack() {
    if (!isBorrowed) return;
    _dueDate = null;
    print('Книга «$title» возвращена');
  }
}
