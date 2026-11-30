class BillItem {
  String bookName;
  String author;
  double price;
  int stock;
  int qty;

  BillItem({
    required this.bookName,
    required this.author,
    required this.price,
    required this.stock,
    required this.qty,
  });

  double get total => price * qty;
}
