import 'library_item.dart';
import 'reading_status.dart';
import 'interfaces.dart';

class Book extends LibraryItem
    implements Searchable, Exportable, Comparable<Book> {
  @override
  final String title;
  final String author;
  final int year;
  final int pages;
  final Set<String> genres;
  final ReadingStatus status;
  double? _rating;

  Book({
    required this.title,
    required this.author,
    this.year = 2000,
    this.pages = 100,
    Set<String>? genres,
    this.status = ReadingStatus.planned,
    double? rating,
  }) : genres = genres ?? <String>{},
       _rating = null {
    if (rating != null) this.rating = rating;
  }

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      title: json['title'] as String,
      author: json['author'] as String,
      year: (json['year'] as num?)?.toInt() ?? 2000,
      pages: (json['pages'] as num?)?.toInt() ?? 100,
      genres: (json['genres'] as List<dynamic>?)?.cast<String>().toSet() ?? {},
      status: ReadingStatus.fromName(json['status'] as String? ?? 'planned'),
      rating: (json['rating'] as num?)?.toDouble(),
    );
  }

  String get shortTitle =>
      title.length <= 20 ? title : '${title.substring(0, 17)}...';
  double get readingHours => pages / 50;
  int get age => DateTime.now().year - year;
  bool get isRated => _rating != null;

  double? get rating => _rating;
  set rating(double? value) {
    if (value != null && (value < 0 || value > 5)) {
      throw ArgumentError('Рейтинг должен быть в диапазоне 0..5');
    }
    _rating = value;
  }

  @override
  String describe() =>
      '«$title» — $author, $year г., $pages стр., статус: ${status.label}'
      '${isRated ? ', рейтинг: ${_rating!.toStringAsFixed(1)}' : ''}';

  @override
  bool matches(String query) {
    final q = query.toLowerCase();
    return title.toLowerCase().contains(q) ||
        author.toLowerCase().contains(q) ||
        genres.any((g) => g.toLowerCase().contains(q));
  }

  @override
  Map<String, dynamic> toJson() => {
    'title': title,
    'author': author,
    'year': year,
    'pages': pages,
    'genres': genres.toList(),
    'status': status.name,
    if (_rating != null) 'rating': _rating,
  };

  @override
  String toString() => 'Book($title, $author, $year)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Book &&
          title == other.title &&
          author == other.author &&
          year == other.year;

  @override
  int get hashCode => Object.hash(title, author, year);

  @override
  int compareTo(Book other) =>
      title.toLowerCase().compareTo(other.title.toLowerCase());

  Book copyWith({
    String? title,
    String? author,
    int? year,
    int? pages,
    Set<String>? genres,
    ReadingStatus? status,
    double? rating,
  }) {
    return Book(
      title: title ?? this.title,
      author: author ?? this.author,
      year: year ?? this.year,
      pages: pages ?? this.pages,
      genres: genres ?? Set.of(this.genres),
      status: status ?? this.status,
      rating: rating ?? _rating,
    );
  }
}
