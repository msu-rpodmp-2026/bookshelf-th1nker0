import 'book.dart';

sealed class LibraryEvent {}

class BookAdded extends LibraryEvent {
  final Book book;
  BookAdded(this.book);
}

class BookRemoved extends LibraryEvent {
  final Book book;
  BookRemoved(this.book);
}

class BookRated extends LibraryEvent {
  final Book book;
  final double rating;
  BookRated(this.book, this.rating);
}
