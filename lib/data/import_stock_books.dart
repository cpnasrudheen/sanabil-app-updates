import 'package:cloud_firestore/cloud_firestore.dart';

/// Imports only books that do not already exist in the books collection.
/// Existing books and their current stock are never overwritten.
Future<int> importMissingStockBooks() async {
  final firestore = FirebaseFirestore.instance;
  final collection = firestore.collection('books');
  final existingSnapshot = await collection.get();
  String key(String value) => value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  final existingNames = existingSnapshot.docs
      .map((doc) => key((doc.data()['name'] ?? '').toString()))
      .where((name) => name.isNotEmpty)
      .toSet();

  final stockBooks = <Map<String, dynamic>>[
  { 'name': "QURAN", 'price': 200.0, 'looseStock': 420, 'packStock': "NO PACK", 'totalStock': 420, 'stockAmount': 84000 },
  { 'name': "HADEES", 'price': 150.0, 'looseStock': 580, 'packStock': "NO PACK", 'totalStock': 580, 'stockAmount': 87000 },
  { 'name': "KG 1 ARABIC", 'price': 100.0, 'looseStock': 37, 'packStock': "70*11=770", 'totalStock': 807, 'stockAmount': 80700 },
  { 'name': "KG 1 MALAYALAM", 'price': 50.0, 'looseStock': 141, 'packStock': "100*8=800", 'totalStock': 941, 'stockAmount': 47050 },
  { 'name': "KG 1 MATHEMATICS", 'price': 150.0, 'looseStock': 95, 'packStock': "50*16=800", 'totalStock': 895, 'stockAmount': 134250 },
  { 'name': "KG 1 ENGLISH", 'price': 200.0, 'looseStock': 82, 'packStock': "40*20=800", 'totalStock': 882, 'stockAmount': 176400 },
  { 'name': "KG 1 WORK BOOK", 'price': 200.0, 'looseStock': 910, 'packStock': "NO PACK", 'totalStock': 910, 'stockAmount': 182000 },
  { 'name': "KG 1 ISLAMIC", 'price': 200.0, 'looseStock': 810, 'packStock': "NO PACK", 'totalStock': 810, 'stockAmount': 162000 },
  { 'name': "KG 1 EVS", 'price': 200.0, 'looseStock': 910, 'packStock': "NO PACK", 'totalStock': 910, 'stockAmount': 136000 },
  { 'name': "KG 2 ARABIC", 'price': 150.0, 'looseStock': 620, 'packStock': "60*7=420", 'totalStock': 1040, 'stockAmount': 156000 },
  { 'name': "KG 2 MALAYALAM", 'price': 100.0, 'looseStock': 40, 'packStock': "60*18=1080", 'totalStock': 1120, 'stockAmount': 112000 },
  { 'name': "KG 2 MATHEMATICS", 'price': 200.0, 'looseStock': 960, 'packStock': "NO PACK", 'totalStock': 960, 'stockAmount': 192000 },
  { 'name': "KG 2 ENGLISH", 'price': 200.0, 'looseStock': 920, 'packStock': "NO PACK", 'totalStock': 920, 'stockAmount': 184000 },
  { 'name': "KG 2 WORK BOOK", 'price': 200.0, 'looseStock': 990, 'packStock': "NO PACK", 'totalStock': 990, 'stockAmount': 198000 },
  { 'name': "KG 2 ISLAMIC", 'price': 250.0, 'looseStock': 870, 'packStock': "NO PACK", 'totalStock': 870, 'stockAmount': 217500 },
  { 'name': "KG 2 EVS", 'price': 200.0, 'looseStock': 940, 'packStock': "N0 PACK", 'totalStock': 940, 'stockAmount': 188000 },
  { 'name': "KG 3 ARABIC", 'price': 100.0, 'looseStock': 315, 'packStock': "72*11=792", 'totalStock': 1107, 'stockAmount': 110700 },
  { 'name': "KG 3 MALAYALAM", 'price': 150.0, 'looseStock': 1100, 'packStock': "60*1=60", 'totalStock': 1160, 'stockAmount': 174000 },
  { 'name': "KG 3 ENGLISH", 'price': 250.0, 'looseStock': 1000, 'packStock': "NO PACK", 'totalStock': 1000, 'stockAmount': 250000 },
  { 'name': "KG 3 MATHEMATICS", 'price': 220.0, 'looseStock': 380, 'packStock': "100*6=600", 'totalStock': 980, 'stockAmount': 215600 },
  { 'name': "KG 3 WORK BOOK", 'price': 230.0, 'looseStock': 161, 'packStock': "75*11=825", 'totalStock': 986, 'stockAmount': 226780 },
  { 'name': "KG 3 EVS", 'price': 230.0, 'looseStock': 236, 'packStock': "130*6=780", 'totalStock': 1016, 'stockAmount': 233680 },
  { 'name': "KG 3 ISLAMIC", 'price': 270.0, 'looseStock': 356, 'packStock': "100*6=600", 'totalStock': 956, 'stockAmount': 258120 },
  { 'name': "STD 1 ARABIC", 'price': 280.0, 'looseStock': 76, 'packStock': "45*18=810", 'totalStock': 886, 'stockAmount': 248080 },
  { 'name': "STD 1 ISLAMIC", 'price': 290.0, 'looseStock': 423, 'packStock': "80*9=720", 'totalStock': 1143, 'stockAmount': 331470 },
  { 'name': "STD 2 ARABIC", 'price': 120.0, 'looseStock': 598, 'packStock': "60*10=600", 'totalStock': 1198, 'stockAmount': 143760 },
  { 'name': "STD 2 ISLAMIC", 'price': 150.0, 'looseStock': 639, 'packStock': "50*7=350", 'totalStock': 989, 'stockAmount': 148350 },
  { 'name': "STD 3 ARABIC", 'price': 150.0, 'looseStock': 102, 'packStock': "60*24=1440", 'totalStock': 1542, 'stockAmount': 231300 },
  { 'name': "STD 3 ISLAMIC", 'price': 200.0, 'looseStock': 401, 'packStock': "40*19=760", 'totalStock': 1161, 'stockAmount': 232200 },
  { 'name': "STD 4 ARABIC", 'price': 180.0, 'looseStock': 41, 'packStock': "60*22=1320", 'totalStock': 1361, 'stockAmount': 244980 },
  { 'name': "STD 4 ISLAMIC", 'price': 250.0, 'looseStock': 499, 'packStock': "30*25=750", 'totalStock': 1245, 'stockAmount': 311250 },
  { 'name': "STD 5 ARABIC", 'price': 200.0, 'looseStock': 844, 'packStock': "60*10=600", 'totalStock': 1440, 'stockAmount': 288000 },
  { 'name': "ISLAM SAMPOORNAM VOL 1", 'price': 250.0, 'looseStock': 26, 'packStock': "25*25=625", 'totalStock': 651, 'stockAmount': 162750 },
  { 'name': "ISLAM SAMPOORNAM VOL 2", 'price': 400.0, 'looseStock': 606, 'packStock': "NO PACK", 'totalStock': 606, 'stockAmount': 242400 },
  { 'name': "ISLAM SAMPOORNAM VOL 3", 'price': 350.0, 'looseStock': 43, 'packStock': "15*2=30", 'totalStock': 73, 'stockAmount': 25550 },
  { 'name': "ISLAM SAMPOORNAM VOL 4", 'price': 400.0, 'looseStock': 26, 'packStock': "15*30=450", 'totalStock': 476, 'stockAmount': 190400 },
  { 'name': "ISLAM SAMPOORNAM VOL 5", 'price': 500.0, 'looseStock': 79, 'packStock': "10*62=620", 'totalStock': 699, 'stockAmount': 349500 },
  { 'name': "ISLAM SAMPOORNAM VOL 6", 'price': 400.0, 'looseStock': 99, 'packStock': "20*31=620", 'totalStock': 719, 'stockAmount': 287600 },
  { 'name': "സ്വര്‍ഗത്തിലെ മുത്തുമണികള്‍", 'price': 50.0, 'looseStock': 270, 'packStock': "NO PACK", 'totalStock': 270, 'stockAmount': 13500 },
  { 'name': "ഖുദുസിന്റെ ഭൂമിയിലുടെ", 'price': 100.0, 'looseStock': 768, 'packStock': "NO PACK", 'totalStock': 768, 'stockAmount': 76800 },
  { 'name': "ഹജ്ജ് ഓര്‍മകുറിപ്പ്", 'price': 180.0, 'looseStock': 713, 'packStock': "NO PACK", 'totalStock': 713, 'stockAmount': 128340 },
  { 'name': "റമദാന്‍ ഡയറി", 'price': 180.0, 'looseStock': 574, 'packStock': "NO PACK", 'totalStock': 574, 'stockAmount': 103320 },
  { 'name': "ഹജ്ജും ഉംറയും", 'price': 250.0, 'looseStock': 24, 'packStock': "65*12=780", 'totalStock': 804, 'stockAmount': 201000 },
  { 'name': "അറിവിന്റെ അടിസ്ഥാന പാഠം", 'price': 200.0, 'looseStock': 91, 'packStock': "25*12=300", 'totalStock': 391, 'stockAmount': 78200 },
  { 'name': "ഒരു ദിവസം 1000 സുന്നത്തുകള്‍", 'price': 100.0, 'looseStock': 158, 'packStock': "70*9=630", 'totalStock': 788, 'stockAmount': 78800 },
  { 'name': "ഹിഫിള് ഹദീസ് ഡയറി", 'price': 375.0, 'looseStock': 67, 'packStock': "20*21=420", 'totalStock': 487, 'stockAmount': 182625 },
  { 'name': "പ്രവാചകവൈദ്യം", 'price': 150.0, 'looseStock': 104, 'packStock': "65*7=455", 'totalStock': 559, 'stockAmount': 83850 },
  { 'name': "സല്‍കര്‍മങ്ങളുടെ സല്‍ഫലങ്ങള്‍", 'price': 100.0, 'looseStock': 168, 'packStock': "70*4=280", 'totalStock': 448, 'stockAmount': 44800 },
  { 'name': "HADEES PADAM VOL 1", 'price': 220.0, 'looseStock': null, 'packStock': null, 'totalStock': null, 'stockAmount': null },
  { 'name': "HADEES PADAM VOL 2", 'price': 240.0, 'looseStock': null, 'packStock': null, 'totalStock': null, 'stockAmount': null },
  { 'name': "HADEES PADAM VOL 3", 'price': 260.0, 'looseStock': null, 'packStock': null, 'totalStock': null, 'stockAmount': null },
  { 'name': "HADEES PADAM VOL 4", 'price': 280.0, 'looseStock': null, 'packStock': null, 'totalStock': null, 'stockAmount': null },
  { 'name': "ആഫിയത്ത് നഷ്ടപെടുന്ന 40 സത്യങ്ങള്‍", 'price': 290.0, 'looseStock': null, 'packStock': null, 'totalStock': null, 'stockAmount': null },
  ];

  final missing = stockBooks.where((book) => !existingNames.contains(key(book['name'] as String))).toList();
  if (missing.isEmpty) return 0;

  WriteBatch batch = firestore.batch();
  int pending = 0;
  int imported = 0;
  for (final book in missing) {
    final name = (book['name'] ?? '').toString();
    final upper = name.toUpperCase();
    String mainCategory = 'OTHER BOOKS';
    String subCategory = '';
    final kgMatch = RegExp(r'^KG\s*([123])\b').firstMatch(upper);
    final stdMatch = RegExp(r'^STD\s*([1-5])\b').firstMatch(upper);
    if (kgMatch != null) {
      mainCategory = 'ASSANABIL PRE SCHOOL';
      subCategory = 'KG ${kgMatch.group(1)} SCHOOL BOOKS';
    } else if (stdMatch != null && stdMatch.group(1) != '5') {
      mainCategory = 'SANABIL INTEGRATED SCHOOL';
      subCategory = 'STD ${stdMatch.group(1)} SCHOOL BOOKS';
    } else if (stdMatch != null) {
      mainCategory = 'SANABIL MADRASA BOOKS';
      subCategory = 'STD 5';
    } else if (upper.startsWith('QURAN') || upper.startsWith('HADEES') || upper.startsWith('ISLAM SAMPOORNAM')) {
      mainCategory = 'SANABIL MADRASA BOOKS';
    }
    final int stock = (book['totalStock'] is num) ? (book['totalStock'] as num).toInt() : 0;
    final ref = collection.doc();
    batch.set(ref, {
      'name': name,
      'author': 'Sanabil Books',
      'mainCategory': mainCategory,
      'subCategory': subCategory,
      'price': (book['price'] as num).toDouble(),
      'stock': stock,
      'looseStock': book['looseStock'],
      'packStock': book['packStock'],
      'totalStock': book['totalStock'],
      'stockAmount': book['stockAmount'],
      'stockSource': 'SANABIL BOOKS STOCK VALUE XLSX',
      'stockPending': book['totalStock'] == null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    pending++;
    imported++;
    if (pending == 450) {
      await batch.commit();
      batch = firestore.batch();
      pending = 0;
    }
  }
  if (pending > 0) await batch.commit();
  return imported;
}
