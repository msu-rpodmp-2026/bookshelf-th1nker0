import 'book.dart';
import 'mixins.dart';

class PaperBook extends Book with Rateable, Loggable, Borrowable {
  final String shelf;

  PaperBook({
    required super.title,
    required super.author,
    required this.shelf,
    super.year,
    super.pages,
    super.genres,
    super.status,
    super.rating,
  });

  @override
  String describe() =>
      '«$title» — печатная ($author, $year), полка: $shelf, статус: ${status.label}';
}
