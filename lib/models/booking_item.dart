class BookingItem {
  final String movieTitle;
  final String screeningTime;
  final int quantity;
  final double unitPrice;
  final double lineTotal;

  const BookingItem({
    required this.movieTitle,
    required this.screeningTime,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'movie_title': movieTitle,
      'screening_time': screeningTime,
      'quantity': quantity,
      'unit_price': unitPrice,
      'line_total': lineTotal,
    };
  }

  factory BookingItem.fromMap(Map<String, Object?> map) {
    return BookingItem(
      movieTitle: map['movie_title'] as String,
      screeningTime: map['screening_time'] as String,
      quantity: map['quantity'] as int,
      unitPrice: (map['unit_price'] as num).toDouble(),
      lineTotal: (map['line_total'] as num).toDouble(),
    );
  }
}
