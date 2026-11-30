import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> importSanabilBooks() async {
  final books = [
    {
      "name": "ഇസ്‌ലാം സമ്പൂർണ്ണ പാഠ്യപദ്ധതി വാള്യം 1",
      "author": "Sanabil",
      "price": 250,
      "stock": 100,
    },
    {
      "name": "ഇസ്‌ലാം സമ്പൂർണ്ണ പാഠ്യപദ്ധതി വാള്യം 2",
      "author": "Sanabil",
      "price": 400,
      "stock": 100,
    },
    {
      "name": "ഇസ്‌ലാം സമ്പൂർണ്ണ പാഠ്യപദ്ധതി വാള്യം 3",
      "author": "Sanabil",
      "price": 350,
      "stock": 100,
    },
    {
      "name": "ഇസ്‌ലാം സമ്പൂർണ്ണ പാഠ്യപദ്ധതി വാള്യം 4",
      "author": "Sanabil",
      "price": 400,
      "stock": 100,
    },
    {
      "name": "ഇസ്‌ലാം സമ്പൂർണ്ണ പാഠ്യപദ്ധതി വാള്യം 5",
      "author": "Sanabil",
      "price": 500,
      "stock": 100,
    },
    {
      "name": "ഇസ്‌ലാം സമ്പൂർണ്ണ പാഠ്യപദ്ധതി വാള്യം 6 (അറബി)",
      "author": "Sanabil",
      "price": 400,
      "stock": 100,
    },
    {
      "name": "KG 1 മലയാള പാഠങ്ങൾ",
      "author": "Sanabil",
      "price": 50,
      "stock": 100,
    },
    {
      "name": "KG 1 അല്ലുഗതുല്‍ അറബിയ്യ",
      "author": "Sanabil",
      "price": 150,
      "stock": 100,
    },
    {
      "name": "KG 1 ENGLISH",
      "author": "Sanabil",
      "price": 200,
      "stock": 100,
    },
    {
      "name": "KG 1 MATHEMATICS",
      "author": "Sanabil",
      "price": 150,
      "stock": 100,
    },
    {
      "name": "KG 1 EVS",
      "author": "Sanabil",
      "price": 150,
      "stock": 100,
    },
    {
      "name": "KG 1 WORK BOOK",
      "author": "Sanabil",
      "price": 200,
      "stock": 100,
    },
    {
      "name": "KG 1 ഇസ്ലാമിക പാഠങ്ങൾ",
      "author": "Sanabil",
      "price": 200,
      "stock": 100,
    },
    {
      "name": "KG 1 ഹദീസ് പാഠം",
      "author": "Sanabil",
      "price": 150,
      "stock": 100,
    },
    {
      "name": "KG 1 ഖുർആൻ",
      "author": "Sanabil",
      "price": 150,
      "stock": 100,
    },
  ];

  for (final book in books) {
    await FirebaseFirestore.instance.collection('books').add(book);
  }

  print("Books Imported Successfully");
}
