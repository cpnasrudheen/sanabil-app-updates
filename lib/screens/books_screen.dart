import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_selector/file_selector.dart';
import 'package:image/image.dart' as img;
import 'package:flutter/material.dart';

import '../data/import_stock_books.dart';
import '../main.dart'; // ഗ്ലോബൽ currentAdminIndex ലഭിക്കുന്നതിനായുള്ള ഇംപോർട്ട്
import '../widgets/premium_ui.dart';

class BooksScreen extends StatefulWidget {
  const BooksScreen({super.key});

  @override
  State<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends State<BooksScreen> {
// ============================================================
// COLORS
// ============================================================

  static const Color bgColor = Color(0xFFF5FAFC);
  static const Color cardColor = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFEAF8FB);
  static const Color fieldColor = Color(0xFFF5FAFC);
  static const Color borderColor = Color(0xFFD8EAF0);

  static const Color cyan = Color(0xFF08AEBB);
  static const Color white = Color(0xFF10233F);
  static const Color muted = Color(0xFF607589);
  static const Color red = Color(0xFFFF5A65);

// ============================================================
// FIREBASE
// ============================================================

  final CollectionReference<Map<String, dynamic>> books =
  FirebaseFirestore.instance.collection('books');

// Dynamic category settings are stored separately so existing book documents
// and the current book/billing workflows remain unchanged.
  final CollectionReference<Map<String, dynamic>> categorySettings =
  FirebaseFirestore.instance.collection('book_category_settings');
  final ValueNotifier<int> _categoryRefresh = ValueNotifier<int>(0);

// ============================================================
// CONTROLLERS
// ============================================================

  static const List<String> mainCategories = [
    'ശരീഅ, ആലിമിയ, ഫദീല COURSE BOOKS',
    'ASSANABIL PRE SCHOOL',
    'SANABIL INTEGRATED SCHOOL',
    'SANABIL MADRASA BOOKS',
    'OTHER BOOKS',
  ];

  static const Map<String, List<String>> subCategories = {
    'ശരീഅ, ആലിമിയ, ഫദീല COURSE BOOKS': ['ശരീഅ', 'ആലിമിയ', 'ഫദീല'],
    'ASSANABIL PRE SCHOOL': [
      'KG 1 SCHOOL BOOKS',
      'KG 2 SCHOOL BOOKS',
      'KG 3 SCHOOL BOOKS'
    ],
    'SANABIL INTEGRATED SCHOOL': [
      'STD 1 SCHOOL BOOKS',
      'STD 2 SCHOOL BOOKS',
      'STD 3 SCHOOL BOOKS',
      'STD 4 SCHOOL BOOKS'
    ],
    'SANABIL MADRASA BOOKS': [
      'KG 1',
      'KG 2',
      'KG 3',
      'STD 1',
      'STD 2',
      'STD 3',
      'STD 4',
      'STD 5',
      'STD 6',
      'STD 7',
      'STD 8',
      'STD 9',
      'STD 10'
    ],
    'OTHER BOOKS': [],
  };

  final TextEditingController searchController = TextEditingController();
  final ScrollController booksScrollController = ScrollController();

  String searchQuery = '';

  int currentPage = 1;
  int rowsPerPage = 10;

// ============================================================
// MULTIPLE SELECTION
// ============================================================

  final Set<String> selectedBookIds = <String>{};

  bool isDeletingSelected = false;

  @override
  void dispose() {
    searchController.dispose();
    booksScrollController.dispose();
    _categoryRefresh.dispose();
    super.dispose();
  }

  Future<void> _importMissingStockBooks() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Import missing stock books?'),
        content: const Text(
          'Existing books will be skipped. Only missing books will be added. Existing stock and prices will not change.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Import')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final count = await importMissingStockBooks();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(count == 0 ? 'All stock-list books already exist. No duplicates added.' : '$count missing books added successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Import failed: $e')));
    }
  }

  // ============================================================
// MAIN BUILD
// ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: PremiumPageEntry(
        child: SafeArea(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: books.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _buildError(snapshot.error.toString());
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: cyan,
                  ),
                );
              }

              final allDocs = snapshot.data?.docs ?? [];

              final String query = searchQuery.trim().toLowerCase();

              final filteredDocs = allDocs.where((doc) {
                final data = doc.data();

                final name = (data['name'] ?? '').toString().toLowerCase();
                final author = (data['author'] ?? '').toString().toLowerCase();
                final mainCategory =
                (data['mainCategory'] ?? '').toString().toLowerCase();
                final subCategory =
                (data['subCategory'] ?? '').toString().toLowerCase();

                return name.contains(query) ||
                    author.contains(query) ||
                    mainCategory.contains(query) ||
                    subCategory.contains(query);
              }).toList();

              final int totalBooks = allDocs.length;

              final int totalStock = allDocs.fold<int>(
                0,
                    (sum, doc) => sum + _getInt(doc.data()['stock']),
              );

              final int lowStock = allDocs.where((doc) {
                final int stock = _getInt(doc.data()['stock']);
                return stock > 0 && stock <= 5;
              }).length;

              final int outOfStock = allDocs.where((doc) {
                return _getInt(doc.data()['stock']) <= 0;
              }).length;

              final int totalPages = filteredDocs.isEmpty
                  ? 1
                  : (filteredDocs.length / rowsPerPage).ceil();

              final int safeCurrentPage = currentPage.clamp(1, totalPages);
              final int startIndex = (safeCurrentPage - 1) * rowsPerPage;
              final int endIndex =
              (startIndex + rowsPerPage).clamp(0, filteredDocs.length);

              final pageDocs = filteredDocs.isEmpty
                  ? <QueryDocumentSnapshot<Map<String, dynamic>>>[]
                  : filteredDocs.sublist(startIndex, endIndex);

              return Padding(
                padding: EdgeInsets.all(
                    MediaQuery.sizeOf(context).width < 700 ? 12 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 22),
                    _buildStatCards(
                      totalBooks: totalBooks,
                      totalStock: totalStock,
                      lowStock: lowStock,
                      outOfStock: outOfStock,
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: _buildBooksTable(
                        pageDocs: pageDocs,
                        filteredCount: filteredDocs.length,
                        totalPages: totalPages,
                        startIndex: startIndex,
                        currentPageValue: safeCurrentPage,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

// ============================================================
// HEADER
// ============================================================

  Widget _buildHeader() {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 850) return _buildDesktopHeader();
        return PremiumGlassCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF08AEBB), Color(0xFF35D5DF)]),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.menu_book_rounded, color: Color(0xFF10233F), size: 25),
                ),
                const SizedBox(width: 10),
                const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Books',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: white,
                                fontSize: 23,
                                fontWeight: FontWeight.w900)),
                        SizedBox(height: 4),
                        Text('Manage all books in your inventory',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: muted, fontSize: 11)),
                      ],
                    )),
              ]),
              const SizedBox(height: 12),
              TextField(
                controller: searchController,
                style: const TextStyle(color: white),
                onChanged: (value) => setState(() {
                  searchQuery = value;
                  currentPage = 1;
                }),
                decoration: InputDecoration(
                  hintText: 'Search books...',
                  hintStyle: const TextStyle(color: muted, fontSize: 13),
                  prefixIcon: const Icon(Icons.search, color: muted),
                  filled: true,
                  fillColor: fieldColor,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: borderColor)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: cyan)),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                SizedBox(
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: _importMissingStockBooks,
                      icon: const Icon(Icons.inventory_2_outlined),
                      label: const Text('Import Stock Books'),
                    )),
                SizedBox(
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: _showBookDialog,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: cyan,
                          foregroundColor: const Color(0xFF00131F),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10))),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Book',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    )),
                if (selectedBookIds.isNotEmpty) ...[
                  Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                          color: cyan.withAlpha(25),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: cyan.withAlpha(102))),
                      child: Text('${selectedBookIds.length} selected',
                          style: const TextStyle(
                              color: cyan, fontWeight: FontWeight.bold))),
                  SizedBox(
                      height: 44,
                      child: ElevatedButton.icon(
                        onPressed:
                        isDeletingSelected ? null : _deleteSelectedBooks,
                        style: ElevatedButton.styleFrom(
                            backgroundColor: red,
                            foregroundColor: Colors.white),
                        icon: isDeletingSelected
                            ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.delete_outline),
                        label: Text(isDeletingSelected
                            ? 'Deleting...'
                            : 'Delete Selected'),
                      )),
                  OutlinedButton.icon(
                      onPressed: () => setState(() => selectedBookIds.clear()),
                      icon: const Icon(Icons.close),
                      label: const Text('Clear')),
                ],
              ]),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDesktopHeader() {
    return PremiumGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: SizedBox(
        height: 65,
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF08AEBB), Color(0xFF35D5DF)]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.menu_book_rounded, color: Color(0xFF10233F), size: 27),
            ),
            const SizedBox(width: 12),
            const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Books',
                  style: TextStyle(
                    color: white,
                    fontSize: 27,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Manage all books in your inventory',
                  style: TextStyle(
                    color: const Color(0xFF607589),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const Spacer(),
            if (selectedBookIds.isNotEmpty) ...[
              Container(
                height: 48,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                ),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cyan.withAlpha(25),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: cyan.withAlpha(102),
                  ),
                ),
                child: Text(
                  '${selectedBookIds.length} selected',
                  style: const TextStyle(
                    color: cyan,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: isDeletingSelected ? null : _deleteSelectedBooks,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: isDeletingSelected
                      ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Icon(
                    Icons.delete_outline_rounded,
                  ),
                  label: Text(
                    isDeletingSelected ? 'Deleting...' : 'Delete Selected',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Clear selection',
                onPressed: () {
                  setState(() {
                    selectedBookIds.clear();
                  });
                },
                icon: const Icon(
                  Icons.close,
                  color: muted,
                ),
              ),
              const SizedBox(width: 5),
            ],
            SizedBox(
              width: selectedBookIds.isEmpty ? 300 : 220,
              height: 48,
              child: TextField(
                controller: searchController,
                style: const TextStyle(
                  color: white,
                ),
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                    currentPage = 1;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search books...',
                  hintStyle: const TextStyle(
                    color: muted,
                    fontSize: 13,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: muted,
                  ),
                  filled: true,
                  fillColor: fieldColor,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 14,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: borderColor,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: cyan,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _importMissingStockBooks,
                icon: const Icon(Icons.inventory_2_outlined),
                label: const Text('Import Stock Books'),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  _showBookDialog();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: cyan,
                  foregroundColor: const Color(0xFF00131F),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add),
                label: const Text(
                  'Add Book',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

// ============================================================
// STAT CARDS
// ============================================================

  Widget _buildStatCards({
    required int totalBooks,
    required int totalStock,
    required int lowStock,
    required int outOfStock,
  }) {
    final cards = <Widget>[
      _statCard(
          icon: Icons.menu_book_rounded,
          title: 'Total Books',
          value: '$totalBooks',
          subtitle: 'All books in system',
          color: cyan),
      _statCard(
          icon: Icons.inventory_2_rounded,
          title: 'Total Stock',
          value: _formatNumber(totalStock),
          subtitle: 'All books in stock',
          color: const Color(0xFF00D4C5)),
      _statCard(
          icon: Icons.warning_amber_rounded,
          title: 'Low Stock',
          value: '$lowStock',
          subtitle: 'Books running low',
          color: const Color(0xFFFFB71C)),
      _statCard(
          icon: Icons.inventory_2_outlined,
          title: 'Out of Stock',
          value: '$outOfStock',
          subtitle: 'Currently out of stock',
          color: red),
    ];
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < 800) {
        // Keep mobile statistics compact in one horizontal row. The previous
        // 2x2 grid consumed too much vertical space and left the inventory
        // Column with only ~95px, causing a bottom RenderFlex overflow.
        // Fit two stat cards fully in the available content width. The
        // remaining cards stay horizontally scrollable without being cut
        // halfway at the edge of a narrow Windows window.
        final double cardWidth =
        ((constraints.maxWidth - 10) / 2).clamp(150.0, 230.0).toDouble();
        return SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: cards.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) => SizedBox(
              width: cardWidth,
              height: 112,
              child: cards[index],
            ),
          ),
        );
      }
      return SizedBox(
          height: 120,
          child: Row(children: [
            for (int i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(width: 15),
              Expanded(child: cards[i]),
            ],
          ]));
    });
  }

  Widget _statCard({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required Color color,
  }) {
    return PremiumGlassCard(
      padding: EdgeInsets.zero,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: borderColor,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 55,
              height: 55,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withAlpha(35),
              ),
              child: Icon(
                icon,
                color: color,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: white,
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

// ============================================================
// BOOKS TABLE
// ============================================================

  Widget _buildBooksTable({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> pageDocs,
    required int filteredCount,
    required int totalPages,
    required int startIndex,
    required int currentPageValue,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Keep the existing table untouched on desktop. On phones, use stacked
        // book cards so columns never collide or overflow the screen width.
        if (constraints.maxWidth < 620) {
          return _buildMobileBooksList(
            pageDocs: pageDocs,
            filteredCount: filteredCount,
            totalPages: totalPages,
            startIndex: startIndex,
            currentPageValue: currentPageValue,
          );
        }
        return _buildDesktopBooksTable(
          pageDocs: pageDocs,
          filteredCount: filteredCount,
          totalPages: totalPages,
          startIndex: startIndex,
          currentPageValue: currentPageValue,
        );
      },
    );
  }

  Widget _buildDesktopBooksTable({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> pageDocs,
    required int filteredCount,
    required int totalPages,
    required int startIndex,
    required int currentPageValue,
  }) {
    return PremiumGlassCard(
      padding: EdgeInsets.zero,
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: borderColor,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            _buildTableHeader(pageDocs),
            Expanded(
              child: pageDocs.isEmpty
                  ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.menu_book_outlined,
                      color: muted,
                      size: 65,
                    ),
                    SizedBox(height: 15),
                    Text(
                      'No books found',
                      style: TextStyle(
                        color: white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              )
                  : Scrollbar(
                controller: booksScrollController,
                thumbVisibility: true,
                child: ListView.builder(
                  controller: booksScrollController,
                  padding: EdgeInsets.zero,
                  itemCount: pageDocs.length,
                  itemBuilder: (context, index) {
                    final doc = pageDocs[index];
                    return _buildBookRow(
                      doc: doc,
                      data: doc.data(),
                    );
                  },
                ),
              ),
            ),
            _buildPagination(
              filteredCount: filteredCount,
              totalPages: totalPages,
              startIndex: startIndex,
              currentItems: pageDocs.length,
              currentPageValue: currentPageValue,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileBooksList({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> pageDocs,
    required int filteredCount,
    required int totalPages,
    required int startIndex,
    required int currentPageValue,
  }) {
    final bool allSelected = pageDocs.isNotEmpty &&
        pageDocs.every((doc) => selectedBookIds.contains(doc.id));
    final bool someSelected =
    pageDocs.any((doc) => selectedBookIds.contains(doc.id));

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: const BoxDecoration(
              color: Color(0xFFF5FAFC),
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Row(
              children: [
                Checkbox(
                  value: allSelected ? true : (someSelected ? null : false),
                  tristate: true,
                  activeColor: cyan,
                  checkColor: const Color(0xFF00131F),
                  side: const BorderSide(color: muted, width: 1.5),
                  onChanged: (_) => _toggleSelectAll(pageDocs),
                ),
                const Expanded(
                  child: Text('Book Inventory',
                      style: TextStyle(
                        color: white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      )),
                ),
                Text('${pageDocs.length} items',
                    style: const TextStyle(
                      color: muted,
                      fontSize: 11,
                    )),
              ],
            ),
          ),
          Expanded(
            child: pageDocs.isEmpty
                ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.menu_book_outlined, color: muted, size: 48),
                    SizedBox(height: 10),
                    Text('No books found',
                        style: TextStyle(
                          color: white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        )),
                  ]),
                ))
                : ListView.separated(
              padding: const EdgeInsets.all(10),
              itemCount: pageDocs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 9),
              itemBuilder: (context, index) {
                final doc = pageDocs[index];
                return _buildMobileBookCard(doc: doc, data: doc.data());
              },
            ),
          ),
          _buildPagination(
            filteredCount: filteredCount,
            totalPages: totalPages,
            startIndex: startIndex,
            currentItems: pageDocs.length,
            currentPageValue: currentPageValue,
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBookCard({
    required QueryDocumentSnapshot<Map<String, dynamic>> doc,
    required Map<String, dynamic> data,
  }) {
    final String name = (data['name'] ?? 'Untitled Book').toString();
    final String author = (data['author'] ?? '').toString();
    final String mainCategory =
    (data['mainCategory'] ?? 'Uncategorized').toString();
    final String subCategory = (data['subCategory'] ?? '').toString();
    final String category = subCategory.trim().isEmpty
        ? mainCategory
        : '$mainCategory • $subCategory';
    final num price = _getNum(data['price']);
    final int stock = _getInt(data['stock']);
    final bool isSelected = selectedBookIds.contains(doc.id);
    final bool isOut = stock <= 0;
    final bool isLow = stock > 0 && stock <= 5;
    final Color statusColor = isOut
        ? red
        : (isLow ? const Color(0xFFFFB71C) : const Color(0xFF28E67A));
    final String status =
    isOut ? 'Out of Stock' : (isLow ? 'Low Stock' : 'In Stock');
    final dynamic image = _firstAvailableBookImage(data);
    final String imageUrl = (data['imageUrl'] ?? '').toString().trim();

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isSelected ? cyan.withAlpha(20) : cardLight.withAlpha(100),
        borderRadius: BorderRadius.circular(12),
        border:
        Border.all(color: isSelected ? cyan.withAlpha(150) : borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 34,
              height: 34,
              child: Checkbox(
                value: isSelected,
                activeColor: cyan,
                checkColor: const Color(0xFF00131F),
                side: const BorderSide(color: muted, width: 1.4),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (value) => setState(() {
                  if (value == true) {
                    selectedBookIds.add(doc.id);
                  } else {
                    selectedBookIds.remove(doc.id);
                  }
                }),
              ),
            ),
            const SizedBox(width: 7),
            Container(
              width: 48,
              height: 58,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                gradient: const LinearGradient(
                    colors: [Color(0xFF078C91), Color(0xFF07515D)]),
              ),
              child:
              _bookImage(image, legacyUrl: imageUrl, width: 48, height: 58),
            ),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800)),
                    if (author.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: muted, fontSize: 11)),
                    ],
                    const SizedBox(height: 5),
                    Text(category,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: cyan, fontSize: 10.5)),
                  ],
                )),
          ]),
          const SizedBox(height: 10),
          Wrap(
              spacing: 8,
              runSpacing: 7,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _mobileInfoChip('Price', '₹ ${price.toStringAsFixed(2)}', cyan),
                _mobileInfoChip('Stock', '$stock', isOut ? red : cyan),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withAlpha(25),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: statusColor.withAlpha(150)),
                  ),
                  child: Text(status,
                      style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                ),
              ]),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(spacing: 6, children: [
              OutlinedButton.icon(
                onPressed: () =>
                    _showBookDialog(document: doc, existingData: data),
                style: OutlinedButton.styleFrom(
                  foregroundColor: cyan,
                  side: const BorderSide(color: borderColor),
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  minimumSize: const Size(0, 34),
                ),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit', style: TextStyle(fontSize: 12)),
              ),
              OutlinedButton.icon(
                onPressed: () => _confirmDelete(doc),
                style: OutlinedButton.styleFrom(
                  foregroundColor: red,
                  side: BorderSide(color: red.withAlpha(120)),
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  minimumSize: const Size(0, 34),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 16),
                label: const Text('Delete', style: TextStyle(fontSize: 12)),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _mobileInfoChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(18),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withAlpha(70)),
      ),
      child: RichText(
          text: TextSpan(children: [
            TextSpan(
                text: '$label: ',
                style: const TextStyle(color: muted, fontSize: 11)),
            TextSpan(
                text: value,
                style: TextStyle(
                    color: color, fontSize: 11, fontWeight: FontWeight.bold)),
          ])),
    );
  }

// ============================================================
// TABLE HEADER + SELECT ALL
// ============================================================

  Widget _buildTableHeader(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> pageDocs,
      ) {
    final bool allSelected = pageDocs.isNotEmpty &&
        pageDocs.every(
              (doc) => selectedBookIds.contains(doc.id),
        );

    final bool someSelected = pageDocs.any(
          (doc) => selectedBookIds.contains(doc.id),
    );

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFF5FAFC),
        border: Border(
          bottom: BorderSide(
            color: borderColor,
          ),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 45,
            child: Checkbox(
              value: allSelected
                  ? true
                  : someSelected
                  ? null
                  : false,
              tristate: true,
              activeColor: cyan,
              checkColor: const Color(0xFF00131F),
              side: const BorderSide(
                color: muted,
                width: 1.5,
              ),
              onChanged: (_) {
                _toggleSelectAll(pageDocs);
              },
            ),
          ),
          const Expanded(
            flex: 5,
            child: Text(
              'Book Details',
              style: TextStyle(
                color: white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Expanded(
            flex: 2,
            child: Text(
              'Category',
              style: TextStyle(
                color: white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Expanded(
            flex: 2,
            child: Text(
              'Price (₹)',
              style: TextStyle(
                color: white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Expanded(
            flex: 1,
            child: Text(
              'Stock',
              style: TextStyle(
                color: white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Expanded(
            flex: 2,
            child: Text(
              'Status',
              style: TextStyle(
                color: white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(
            width: 110,
            child: Text(
              'Actions',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

// ============================================================
// SELECT ALL
// ============================================================

  void _toggleSelectAll(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> pageDocs,
      ) {
    if (pageDocs.isEmpty) return;

    final bool allSelected = pageDocs.every(
          (doc) => selectedBookIds.contains(doc.id),
    );

    setState(() {
      if (allSelected) {
        for (final doc in pageDocs) {
          selectedBookIds.remove(doc.id);
        }
      } else {
        for (final doc in pageDocs) {
          selectedBookIds.add(doc.id);
        }
      }
    });
  }

// ============================================================
// BOOK ROW
// ============================================================

  Widget _buildBookRow({
    required QueryDocumentSnapshot<Map<String, dynamic>> doc,
    required Map<String, dynamic> data,
  }) {
    final String name = (data['name'] ?? 'Untitled Book').toString();
    final String author = (data['author'] ?? '').toString();
    final dynamic image1 = _firstAvailableBookImage(data);
    final String imageUrl = (data['imageUrl'] ?? '').toString().trim();

// IMAGE DIAGNOSTICS: show exact Firestore field types for this book.
    debugPrint('''
========== BOOK IMAGE DEBUG ==========
Book: ${data['name']}
Document ID: ${doc.id}
image1 type: ${data['image1']?.runtimeType}
image2 type: ${data['image2']?.runtimeType}
image3 type: ${data['image3']?.runtimeType}
image1 exists: ${data.containsKey('image1')}
image2 exists: ${data.containsKey('image2')}
image3 exists: ${data.containsKey('image3')}
imageUrl type: ${data['imageUrl']?.runtimeType}
selected image type: ${image1?.runtimeType}
======================================
''');
    final String mainCategory =
    (data['mainCategory'] ?? 'Uncategorized').toString();
    final String subCategory = (data['subCategory'] ?? '').toString();

    final String category = subCategory.trim().isEmpty
        ? mainCategory
        : '$mainCategory • $subCategory';

    final num price = _getNum(data['price']);
    final int stock = _getInt(data['stock']);

    final bool isOut = stock <= 0;
    final bool isLow = stock > 0 && stock <= 5;
    final bool isSelected = selectedBookIds.contains(doc.id);

    final Color statusColor = isOut
        ? red
        : isLow
        ? const Color(0xFFFFB71C)
        : const Color(0xFF28E67A);

    final String status = isOut
        ? 'Out of Stock'
        : isLow
        ? 'Low Stock'
        : 'In Stock';

    return Container(
      height: 82,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: isSelected ? cyan.withAlpha(20) : cardLight.withAlpha(89),
        border: Border(
          bottom: const BorderSide(
            color: borderColor,
          ),
          left: isSelected
              ? const BorderSide(
            color: cyan,
            width: 3,
          )
              : BorderSide.none,
        ),
      ),
      child: Row(
        children: [
// CHECKBOX
          SizedBox(
            width: 45,
            child: Checkbox(
              value: isSelected,
              activeColor: cyan,
              checkColor: const Color(0xFF00131F),
              side: const BorderSide(
                color: muted,
                width: 1.5,
              ),
              onChanged: (value) {
                setState(() {
                  if (value == true) {
                    selectedBookIds.add(doc.id);
                  } else {
                    selectedBookIds.remove(doc.id);
                  }
                });
              },
            ),
          ),

// BOOK DETAILS
          Expanded(
            flex: 5,
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 58,
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF078C91),
                        Color(0xFF07515D),
                      ],
                    ),
                  ),
                  child: _bookImage(
                    image1,
                    legacyUrl: imageUrl,
                    width: 50,
                    height: 58,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Author: $author',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

// CATEGORY
          Expanded(
            flex: 2,
            child: Text(
              category,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: cyan,
                fontSize: 12,
              ),
            ),
          ),

// PRICE
          Expanded(
            flex: 2,
            child: Text(
              '₹ ${price.toStringAsFixed(2)}',
              style: const TextStyle(
                color: white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

// STOCK
          Expanded(
            flex: 1,
            child: Text(
              '$stock',
              style: TextStyle(
                color: isOut ? red : cyan,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

// STATUS
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withAlpha(25),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: statusColor.withAlpha(165),
                  ),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
          ),

// ACTIONS
          SizedBox(
            width: 110,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _actionButton(
                  icon: Icons.edit_outlined,
                  color: cyan,
                  onTap: () {
                    _showBookDialog(
                      document: doc,
                      existingData: data,
                    );
                  },
                ),
                const SizedBox(width: 8),
                _actionButton(
                  icon: Icons.delete_outline_rounded,
                  color: red,
                  onTap: () {
                    _confirmDelete(doc);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

// ============================================================
// ACTION BUTTON
// ============================================================

  Widget _actionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withAlpha(17),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: color.withAlpha(89),
            ),
          ),
          child: Icon(
            icon,
            color: color,
            size: 19,
          ),
        ),
      ),
    );
  }

// ============================================================
// PAGINATION
// ============================================================

  Widget _buildPagination({
    required int filteredCount,
    required int totalPages,
    required int startIndex,
    required int currentItems,
    required int currentPageValue,
  }) {
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth >= 620) {
        // Preserve the original Windows/Desktop pagination exactly.
        return _buildDesktopPagination(
          filteredCount: filteredCount,
          totalPages: totalPages,
          startIndex: startIndex,
          currentItems: currentItems,
          currentPageValue: currentPageValue,
        );
      }

      final int start = filteredCount == 0 ? 0 : startIndex + 1;
      final int end = startIndex + currentItems;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: const BoxDecoration(
          color: Color(0xFFF5FAFC),
          border: Border(top: BorderSide(color: borderColor)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Showing $start–$end of $filteredCount books',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: white, fontSize: 10.5)),
          const SizedBox(height: 2),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 34, minHeight: 30),
              padding: EdgeInsets.zero,
              onPressed: currentPageValue > 1
                  ? () {
                setState(() => currentPage = currentPageValue - 1);
                _scrollBooksToTop();
              }
                  : null,
              icon: const Icon(Icons.chevron_left, size: 21),
              color: white,
            ),
            Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                      color: cyan.withAlpha(30),
                      borderRadius: BorderRadius.circular(7)),
                  child: Text('Page $currentPageValue of $totalPages',
                      maxLines: 1,
                      style: const TextStyle(
                          color: cyan, fontSize: 11, fontWeight: FontWeight.bold)),
                )),
            IconButton(
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 34, minHeight: 30),
              padding: EdgeInsets.zero,
              onPressed: currentPageValue < totalPages
                  ? () {
                setState(() => currentPage = currentPageValue + 1);
                _scrollBooksToTop();
              }
                  : null,
              icon: const Icon(Icons.chevron_right, size: 21),
              color: white,
            ),
          ]),
        ]),
      );
    });
  }

  Widget _buildDesktopPagination({
    required int filteredCount,
    required int totalPages,
    required int startIndex,
    required int currentItems,
    required int currentPageValue,
  }) {
    final int start = filteredCount == 0 ? 0 : startIndex + 1;
    final int end = startIndex + currentItems;

    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFF5FAFC),
        border: Border(
          top: BorderSide(
            color: borderColor,
          ),
        ),
      ),
      child: Row(
        children: [
          Text(
            'Showing $start to $end of $filteredCount books',
            style: const TextStyle(
              color: white,
              fontSize: 12,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: currentPageValue > 1
                ? () {
              setState(() {
                currentPage = currentPageValue - 1;
              });
              _scrollBooksToTop();
            }
                : null,
            icon: const Icon(
              Icons.chevron_left,
            ),
            color: white,
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: cyan.withAlpha(30),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              'Page $currentPageValue of $totalPages',
              style: const TextStyle(
                color: cyan,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            onPressed: currentPageValue < totalPages
                ? () {
              setState(() {
                currentPage = currentPageValue + 1;
              });
              _scrollBooksToTop();
            }
                : null,
            icon: const Icon(
              Icons.chevron_right,
            ),
            color: white,
          ),
          const Spacer(),
          const Text(
            'Rows:',
            style: TextStyle(
              color: white,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
            ),
            decoration: BoxDecoration(
              color: fieldColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: borderColor,
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: rowsPerPage,
                dropdownColor: cardColor,
                style: const TextStyle(
                  color: white,
                ),
                items: const [
                  DropdownMenuItem(
                    value: 5,
                    child: Text('5'),
                  ),
                  DropdownMenuItem(
                    value: 10,
                    child: Text('10'),
                  ),
                  DropdownMenuItem(
                    value: 20,
                    child: Text('20'),
                  ),
                  DropdownMenuItem(
                    value: 50,
                    child: Text('50'),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;

                  setState(() {
                    rowsPerPage = value;
                    currentPage = 1;
                  });

                  _scrollBooksToTop();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

// ============================================================
// PRESET / PDF BOOK CATALOGUE
// ============================================================

  static List<Map<String, dynamic>> _presetBooks() {
    List<Map<String, dynamic>> make(
        String main,
        String sub,
        Map<String, num> items,
        ) {
      return items.entries
          .map((e) => <String, dynamic>{
        'name': e.key,
        'mainCategory': main,
        'subCategory': sub,
        'price': e.value.toDouble(),
      })
          .toList();
    }

    return <Map<String, dynamic>>[
      ...make(
        'ശരീഅ, ആലിമിയ, ഫദീല COURSE BOOKS',
        'ശരീഅ',
        {
          'ഇസ്‌ലാം സമ്പൂർണ്ണ പാഠ്യപദ്ധതി വാള്യം 1': 250,
          'ഇസ്‌ലാം സമ്പൂർണ്ണ പാഠ്യപദ്ധതി വാള്യം 2': 400,
        },
      ),
      ...make(
        'ശരീഅ, ആലിമിയ, ഫദീല COURSE BOOKS',
        'ആലിമിയ',
        {
          'ഇസ്‌ലാം സമ്പൂർണ്ണ പാഠ്യപദ്ധതി വാള്യം 3': 350,
          'ഇസ്‌ലാം സമ്പൂർണ്ണ പാഠ്യപദ്ധതി വാള്യം 4': 400,
        },
      ),
      ...make(
        'ശരീഅ, ആലിമിയ, ഫദീല COURSE BOOKS',
        'ഫദീല',
        {
          'ഇസ്‌ലാം സമ്പൂർണ്ണ പാഠ്യപദ്ധതി വാള്യം 5': 500,
          'ഇസ്‌ലാം സമ്പൂർണ്ണ പാഠ്യപദ്ധതി വാള്യം 6 (അറബി)': 400,
        },
      ),
      ...make('ASSANABIL PRE SCHOOL', 'KG 1 SCHOOL BOOKS', {
        'മലയാളം പാഠങ്ങൾ': 50,
        'അല്ലുഗതുല്‍ അറബീയ്യ': 150,
        'ENGLISH': 200,
        'MATHEMATICS': 150,
        'EVS': 150,
        'WORK BOOK': 200,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 200,
        'ഹദീസ് പാഠം': 150,
        'ഖുർആൻ': 200,
      }),
      ...make('ASSANABIL PRE SCHOOL', 'KG 2 SCHOOL BOOKS', {
        'മലയാളം പാഠങ്ങൾ': 100,
        'അല്ലുഗതുല്‍ അറബീയ്യ': 150,
        'ENGLISH': 200,
        'MATHEMATICS': 200,
        'EVS': 200,
        'WORK BOOK': 200,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 250,
        'ഹദീസ് പാഠം': 150,
        'ഖുർആൻ': 200,
      }),
      ...make('ASSANABIL PRE SCHOOL', 'KG 3 SCHOOL BOOKS', {
        'മലയാളം പാഠങ്ങൾ': 150,
        'അല്ലുഗതുല്‍ അറബീയ്യ': 100,
        'ENGLISH': 250,
        'MATHEMATICS': 220,
        'EVS': 230,
        'WORK BOOK': 230,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 270,
        'ഹദീസ് പാഠം': 150,
        'ഖുർആൻ': 200,
      }),
      ...make('SANABIL INTEGRATED SCHOOL', 'STD 1 SCHOOL BOOKS', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 280,
        'മലയാളം പാഠങ്ങൾ': 150,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 290,
        'HINDI': 0,
        'ENGLISH': 0,
        'MATHEMATICS': 0,
        'HADEES 1 (حديث 1-10)': 220,
        'QURAN & HIFIZ (JUZZ 29)': 0,
        'THAFSEER': 0,
      }),
      ...make('SANABIL INTEGRATED SCHOOL', 'STD 2 SCHOOL BOOKS', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 120,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 150,
        'ENGLISH': 0,
        'MATHEMATICS': 0,
        'HINDI': 0,
        'HADEES 2 (حديث 11-20)': 240,
        'QURAN & HIFIZ (JUZZ 28)': 0,
        'THAFSEER': 0,
      }),
      ...make('SANABIL INTEGRATED SCHOOL', 'STD 3 SCHOOL BOOKS', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 150,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 200,
        'EVS': 0,
        'ARTS': 0,
        'ENGLISH': 0,
        'MATHEMATICS': 0,
        'HINDI': 0,
        'HADEES 3 (حديث 21-30)': 260,
        'QURAN & HIFIZ (JUZZ 27)': 0,
        'THAFSEER': 0,
      }),
      ...make('SANABIL INTEGRATED SCHOOL', 'STD 4 SCHOOL BOOKS', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 180,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 250,
        'EVS': 0,
        'ARTS': 0,
        'ENGLISH': 0,
        'MATHEMATICS': 0,
        'HINDI': 0,
        'HADEES 4 (حديث 31-40)': 280,
        'QURAN & HIFIZ (JUZZ 26)': 0,
        'തജ്‌വീദ്': 0,
        'THAFSEER': 0,
      }),
      ...make('SANABIL MADRASA BOOKS', 'KG 1', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 150,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 200,
        'ഹദീസ് പാഠം': 150,
        'ഖുർആൻ': 200,
      }),
      ...make('SANABIL MADRASA BOOKS', 'KG 2', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 150,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 250,
        'ഹദീസ് പാഠം': 150,
        'ഖുർആൻ': 200,
      }),
      ...make('SANABIL MADRASA BOOKS', 'KG 3', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 100,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 270,
        'ഹദീസ് പാഠം': 150,
        'ഖുർആൻ': 200,
      }),
      ...make('SANABIL MADRASA BOOKS', 'STD 1', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 280,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 290,
        'HADEES': 220,
        'QURAN & HIFIZ (JUZZ 29)': 0,
        'THAFSEER': 0,
      }),
      ...make('SANABIL MADRASA BOOKS', 'STD 2', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 120,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 150,
        'HADEES': 240,
        'QURAN & HIFIZ (JUZZ 28)': 0,
        'THAFSEER': 0,
      }),
      ...make('SANABIL MADRASA BOOKS', 'STD 3', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 150,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 200,
        'HADEES': 260,
        'QURAN & HIFIZ (JUZZ 27)': 0,
        'THAFSEER': 0,
      }),
      ...make('SANABIL MADRASA BOOKS', 'STD 4', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 180,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 250,
        'HADEES': 280,
        'QURAN & HIFIZ (JUZZ 26)': 0,
        'തജ്‌വീദ്': 0,
        'THAFSEER': 0,
      }),
      ...make('SANABIL MADRASA BOOKS', 'STD 5', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 200,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 0,
        'HADEES': 290,
        'QURAN & HIFIZ (JUZZ 25)': 0,
        'തജ്‌വീദ്': 0,
        'THAFSEER': 0,
      }),
      ...make('SANABIL MADRASA BOOKS', 'STD 6', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 0,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 0,
        'HADEES': 0,
        'QURAN & HIFIZ (JUZZ 24)': 0,
        'THAFSEER': 0,
      }),
      ...make('SANABIL MADRASA BOOKS', 'STD 7', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 0,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 0,
        'HADEES': 0,
        'QURAN & HIFIZ (JUZZ 23)': 0,
        'THAFSEER': 0,
      }),
      ...make('SANABIL MADRASA BOOKS', 'STD 8', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 0,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 0,
        'HADEES': 0,
        'QURAN & HIFIZ (JUZZ 22)': 0,
        'THAFSEER': 0,
      }),
      ...make('SANABIL MADRASA BOOKS', 'STD 9', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 0,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 0,
        'HADEES': 0,
        'QURAN & HIFIZ (JUZZ 21)': 0,
        'THAFSEER': 0,
      }),
      ...make('SANABIL MADRASA BOOKS', 'STD 10', {
        'അല്ലുഗതുല്‍ അറബീയ്യ': 0,
        'ഇസ്‌ലാമിക് പാഠങ്ങൾ': 0,
        'HADEES': 0,
        'QURAN & HIFIZ (JUZZ 20)': 0,
        'THAFSEER': 0,
      }),
      ...make('OTHER BOOKS', '', {
        'സൽകർമ്മങ്ങളുടെ സൽഫലങ്ങൾ': 100,
        'പ്രവാചക വൈദ്യം': 150,
        'ഹജ്ജ് ഓർമ്മക്കുറിപ്പുകൾ': 180,
        'ഹിഫ്ളുൽ ഹദീസ് ഡയറി': 375,
        'ഹിഫ്ളുൽ ഖുർആൻ ഡയറി': 200,
        'നബിചര്യയിലെ ഹജ്ജും ഉംറയും': 250,
        'റമദാൻ ഡയറി': 180,
        'ഖുദുസിന്റെ ഭൂമിയിലൂടെ': 100,
        'അറിവിന്റെ അടിസ്ഥാന പാഠങ്ങൾ': 300,
        'ഒരു നിമിഷം ഒരായിരം അനുഗ്രഹങ്ങൾ': 0,
        'ഒരു ഉപ്പ മകന് നൽകിയ 125 ഉപദേശങ്ങൾ': 100,
        'യുവാക്കളോട് 101 ഉപദേശങ്ങൾ': 100,
        'ഒരു ദിവസം 1000 സുന്നത്തുകൾ': 100,
      }),
    ];
  }

// ============================================================
// FREE FIRESTORE BOOK IMAGE STORAGE
// ============================================================
//
// Firebase Storage is intentionally NOT used here.
// Images are resized/compressed and stored as Firestore Blob fields.
//
  Future<Uint8List> _prepareBookImage(XFile file) async {
    final Uint8List original = await file.readAsBytes();
    final img.Image? decoded = img.decodeImage(original);

    if (decoded == null) {
      throw Exception('Could not read the selected image.');
    }

    img.Image resized = decoded;
    if (decoded.width > 800) {
      resized = img.copyResize(decoded, width: 800);
    }

    for (final quality in <int>[78, 68, 58, 48]) {
      final bytes = Uint8List.fromList(
        img.encodeJpg(resized, quality: quality),
      );
      if (bytes.length <= 230 * 1024) {
        return bytes;
      }
    }

    resized = img.copyResize(resized, width: 600);
    final bytes = Uint8List.fromList(
      img.encodeJpg(resized, quality: 45),
    );

    if (bytes.length > 230 * 1024) {
      throw Exception(
        'The image is too large even after compression. '
            'Please choose a simpler book-cover image.',
      );
    }

    return bytes;
  }

  Blob? _asBlob(dynamic value) {
    if (value == null) return null;

// Firestore's native Blob value.
    if (value is Blob) {
      return value.bytes.isEmpty ? null : value;
    }

// Firestore may expose binary data directly, depending on platform/version.
    if (value is Uint8List) {
      return value.isEmpty ? null : Blob(value);
    }
    if (value is List<int>) {
      if (value.isEmpty) return null;
      return Blob(Uint8List.fromList(value));
    }

// Tolerate a generic list containing integer byte values.
    if (value is List) {
      try {
        final bytes = value.map((item) => (item as num).toInt()).toList();
        if (bytes.isEmpty || bytes.any((byte) => byte < 0 || byte > 255)) {
          return null;
        }
        return Blob(Uint8List.fromList(bytes));
      } catch (_) {
        return null;
      }
    }

// Support legacy Base64 image strings, including data:image/... URLs.
    if (value is String) {
      try {
        var encoded = value.trim();
        if (encoded.startsWith('data:')) {
          final commaIndex = encoded.indexOf(',');
          if (commaIndex < 0) return null;
          encoded = encoded.substring(commaIndex + 1);
        }
        encoded = encoded.replaceAll(RegExp(r'\s+'), '');
        if (encoded.isEmpty) return null;

        final remainder = encoded.length % 4;
        if (remainder != 0) {
          encoded += '=' * (4 - remainder);
        }

        final bytes = Uint8List.fromList(base64Decode(encoded));
        return bytes.isEmpty ? null : Blob(bytes);
      } catch (_) {
        return null;
      }
    }

    debugPrint('Unsupported book image value type: ${value.runtimeType}');
    return null;
  }

// Returns the first actual image value available on a book record.
// Some older records may have image1 empty/Boolean while image2/image3
// contains the real Base64/Blob image.
  dynamic _firstAvailableBookImage(Map<String, dynamic> data) {
    for (final key in <String>['image1', 'image2', 'image3']) {
      final value = data[key];
      if (_asBlob(value) != null) return value;
    }
    return null;
  }

  Widget _bookImage(
      dynamic imageData, {
        String legacyUrl = '',
        double width = 72,
        double height = 88,
        BoxFit fit = BoxFit.cover,
      }) {
    final Blob? blob = _asBlob(imageData);

    if (blob != null && blob.bytes.isNotEmpty) {
      debugPrint('Book image loaded: ${blob.bytes.length} bytes');
      return Image.memory(
        blob.bytes,
        width: width,
        height: height,
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (_, error, ___) {
          debugPrint('Book image decode failed: $error');
          return const Icon(
            Icons.broken_image_outlined,
            color: Colors.white,
            size: 27,
          );
        },
      );
    }

    debugPrint(
      'No usable book image. valueType=${imageData?.runtimeType}, '
          'legacyUrlPresent=${legacyUrl.trim().isNotEmpty}',
    );

    if (legacyUrl.trim().isNotEmpty) {
      return Image.network(
        legacyUrl.trim(),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, error, ___) {
          debugPrint('Legacy book image URL failed: $error');
          return const Icon(
            Icons.broken_image_outlined,
            color: Colors.white,
            size: 27,
          );
        },
      );
    }

    return const Icon(
      Icons.menu_book_rounded,
      color: Colors.white,
      size: 27,
    );
  }

// ============================================================
// CATEGORY MANAGEMENT (ADDITIVE; EXISTING BOOK WORKFLOWS PRESERVED)
// ============================================================

  Future<void> _showCategoryManagementDialog() async {
    final mainController = TextEditingController();
    final subController = TextEditingController();
    final nameControllerForCategory = TextEditingController();
    String selectedParent = mainCategories.first;
    String selectedBookSubCategory = '';
    bool saving = false;

    List<String> getMainNames(
        List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
      final names = <String>{...mainCategories};
      for (final doc in docs) {
        final data = doc.data();
        if (data['type'] == 'main') {
          final name = (data['name'] ?? '').toString().trim();
          if (name.isNotEmpty) names.add(name);
        }
      }
      return names.toList();
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          return SizedBox(
            child: AlertDialog(
              backgroundColor: cardColor,
              title: const Text(
                'Manage Categories',
                style: TextStyle(color: white, fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: MediaQuery.sizeOf(dialogContext).width * 0.82,
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: categorySettings.snapshots(),
                  builder: (context, snapshot) {
                    final docs = snapshot.data?.docs ?? [];
                    final mainNames = getMainNames(docs);
                    if (!mainNames.contains(selectedParent)) {
                      selectedParent = mainNames.first;
                    }
                    final customSubs = docs.where((doc) {
                      final data = doc.data();
                      return data['type'] == 'sub' &&
                          data['parent'] == selectedParent;
                    }).toList();
                    final availableSubNames = <String>{
                      ...(subCategories[selectedParent] ?? const <String>[]),
                      ...customSubs
                          .map((doc) => (doc.data()['name'] ?? '').toString()),
                    }.where((name) => name.trim().isNotEmpty).toList();
                    if (availableSubNames.isNotEmpty &&
                        !availableSubNames.contains(selectedBookSubCategory)) {
                      selectedBookSubCategory = availableSubNames.first;
                    }

                    Widget field(
                        TextEditingController controller, String label) {
                      return TextField(
                        controller: controller,
                        style: const TextStyle(color: white),
                        decoration: InputDecoration(
                          labelText: label,
                          labelStyle: const TextStyle(color: muted),
                          filled: true,
                          fillColor: fieldColor,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(9),
                            borderSide: const BorderSide(color: borderColor),
                          ),
                        ),
                      );
                    }

                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Main Categories',
                              style: TextStyle(
                                  color: cyan, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          field(mainController, 'New Main Category'),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: saving
                                  ? null
                                  : () async {
                                final name = mainController.text.trim();
                                if (name.isEmpty) return;
                                if (mainNames.any((v) =>
                                v.toLowerCase() ==
                                    name.toLowerCase())) {
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Category already exists')),
                                  );
                                  return;
                                }
                                setDialogState(() => saving = true);
                                try {
                                  await categorySettings.add({
                                    'type': 'main',
                                    'name': name,
                                    'createdAt':
                                    FieldValue.serverTimestamp(),
                                  });
                                  mainController.clear();
                                  setDialogState(() => saving = false);
                                  _categoryRefresh.value++;
                                } catch (e) {
                                  setDialogState(() => saving = false);
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(
                                    SnackBar(
                                        content: Text(
                                            'Could not save category: $e')),
                                  );
                                }
                              },
                              icon: const Icon(Icons.add),
                              label: const Text('Add Main Category'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...docs
                              .where((doc) => doc.data()['type'] == 'main')
                              .map((doc) {
                            final name = (doc.data()['name'] ?? '').toString();
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(name,
                                  style: const TextStyle(color: white)),
                              trailing: IconButton(
                                tooltip: 'Delete category',
                                icon: const Icon(Icons.delete_outline,
                                    color: red),
                                onPressed: saving
                                    ? null
                                    : () async {
                                  final used = await books
                                      .where('mainCategory',
                                      isEqualTo: name)
                                      .limit(1)
                                      .get();
                                  if (used.docs.isNotEmpty) {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'This category is used by books. Reassign those books before deleting it.')),
                                    );
                                    return;
                                  }
                                  await doc.reference.delete();
                                },
                              ),
                            );
                          }),
                          const Divider(color: borderColor, height: 26),
                          const Text('Sub Categories / Classes',
                              style: TextStyle(
                                  color: cyan, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: selectedParent,
                            isExpanded: true,
                            dropdownColor: cardColor,
                            style: const TextStyle(color: white),
                            decoration: InputDecoration(
                              labelText: 'Parent Main Category',
                              labelStyle: const TextStyle(color: muted),
                              filled: true,
                              fillColor: fieldColor,
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(9),
                                borderSide:
                                const BorderSide(color: borderColor),
                              ),
                            ),
                            items: mainNames
                                .map((name) => DropdownMenuItem(
                              value: name,
                              child: Text(name,
                                  overflow: TextOverflow.ellipsis),
                            ))
                                .toList(),
                            onChanged: (value) {
                              if (value != null)
                                setDialogState(() => selectedParent = value);
                            },
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: availableSubNames
                                .contains(selectedBookSubCategory)
                                ? selectedBookSubCategory
                                : null,
                            isExpanded: true,
                            dropdownColor: cardColor,
                            style: const TextStyle(color: white),
                            decoration: InputDecoration(
                              labelText: 'Select Class for Book Names',
                              labelStyle: const TextStyle(color: muted),
                              filled: true,
                              fillColor: fieldColor,
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(9),
                                borderSide:
                                const BorderSide(color: borderColor),
                              ),
                            ),
                            items: availableSubNames
                                .map((name) => DropdownMenuItem(
                              value: name,
                              child: Text(name,
                                  overflow: TextOverflow.ellipsis),
                            ))
                                .toList(),
                            onChanged: (value) {
                              if (value != null)
                                setDialogState(
                                        () => selectedBookSubCategory = value);
                            },
                          ),
                          const SizedBox(height: 8),
                          field(subController, 'New Sub Category / Class'),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: saving
                                  ? null
                                  : () async {
                                final name = subController.text.trim();
                                if (name.isEmpty) return;
                                final existing = <String>{
                                  ...(subCategories[selectedParent] ??
                                      const <String>[]),
                                  ...customSubs.map((doc) =>
                                      (doc.data()['name'] ?? '')
                                          .toString()),
                                };
                                if (existing.any((v) =>
                                v.toLowerCase() ==
                                    name.toLowerCase())) {
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Sub category already exists')),
                                  );
                                  return;
                                }
                                setDialogState(() => saving = true);
                                try {
                                  await categorySettings.add({
                                    'type': 'sub',
                                    'name': name,
                                    'parent': selectedParent,
                                    'createdAt':
                                    FieldValue.serverTimestamp(),
                                  });
                                  subController.clear();
                                  setDialogState(() => saving = false);
                                } catch (e) {
                                  setDialogState(() => saving = false);
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(
                                    SnackBar(
                                        content: Text(
                                            'Could not save sub category: $e')),
                                  );
                                }
                              },
                              icon: const Icon(Icons.add),
                              label: const Text('Add Sub Category'),
                            ),
                          ),
                          ...customSubs.map((doc) {
                            final name = (doc.data()['name'] ?? '').toString();
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(name,
                                  style: const TextStyle(color: white)),
                              trailing: IconButton(
                                tooltip: 'Delete sub category',
                                icon: const Icon(Icons.delete_outline,
                                    color: red),
                                onPressed: saving
                                    ? null
                                    : () async {
                                  final used = await books
                                      .where('mainCategory',
                                      isEqualTo: selectedParent)
                                      .where('subCategory',
                                      isEqualTo: name)
                                      .limit(1)
                                      .get();
                                  if (used.docs.isNotEmpty) {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'This sub category is used by books. Reassign those books before deleting it.')),
                                    );
                                    return;
                                  }
                                  await doc.reference.delete();
                                },
                              ),
                            );
                          }),
                          const Divider(color: borderColor, height: 26),
                          const Text('Book Names',
                              style: TextStyle(
                                  color: cyan, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          const Text(
                            'Add or remove reusable names for the selected class. Existing book records are not deleted.',
                            style: TextStyle(color: muted, fontSize: 12),
                          ),
                          const SizedBox(height: 8),
                          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                            stream: categorySettings
                                .where('type', isEqualTo: 'book')
                                .snapshots(),
                            builder: (context, bookNameSnapshot) {
                              final bookNameDocs =
                              (bookNameSnapshot.data?.docs ?? [])
                                  .where((doc) =>
                              doc.data()['mainCategory'] ==
                                  selectedParent &&
                                  (doc.data()['subCategory'] ?? '') ==
                                      selectedBookSubCategory)
                                  .toList();
                              return Column(
                                children: [
                                  field(nameControllerForCategory,
                                      'New Book Name'),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: saving
                                          ? null
                                          : () async {
                                        final name =
                                        nameControllerForCategory.text
                                            .trim();
                                        if (name.isEmpty) return;
                                        final existingNames = <String>{
                                          ..._presetBooks()
                                              .where((b) =>
                                          b['mainCategory'] ==
                                              selectedParent)
                                              .map((b) => b['name']
                                              .toString()
                                              .toLowerCase()),
                                          ...bookNameDocs.map((doc) =>
                                              (doc.data()['name'] ?? '')
                                                  .toString()
                                                  .toLowerCase()),
                                        };
                                        if (existingNames.contains(
                                            name.toLowerCase())) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                                content: Text(
                                                    'Book name already exists')),
                                          );
                                          return;
                                        }
                                        setDialogState(
                                                () => saving = true);
                                        try {
                                          await categorySettings.add({
                                            'type': 'book',
                                            'name': name,
                                            'mainCategory':
                                            selectedParent,
                                            'subCategory':
                                            selectedBookSubCategory,
                                            'price': 0,
                                            'createdAt': FieldValue
                                                .serverTimestamp(),
                                          });
                                          nameControllerForCategory
                                              .clear();
                                          setDialogState(
                                                  () => saving = false);
                                        } catch (e) {
                                          setDialogState(
                                                  () => saving = false);
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                                content: Text(
                                                    'Could not save book name: $e')),
                                          );
                                        }
                                      },
                                      icon: const Icon(Icons.add),
                                      label: const Text('Add Book Name'),
                                    ),
                                  ),
                                  ...bookNameDocs.map((doc) {
                                    final name =
                                    (doc.data()['name'] ?? '').toString();
                                    return ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(name,
                                          style: const TextStyle(color: white)),
                                      trailing: IconButton(
                                        icon: const Icon(Icons.delete_outline,
                                            color: red),
                                        onPressed: saving
                                            ? null
                                            : () async {
                                          final used = await books
                                              .where('name',
                                              isEqualTo: name)
                                              .limit(1)
                                              .get();
                                          if (used.docs.isNotEmpty) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                  content: Text(
                                                      'This name is already used by a book. Existing book data will not be deleted.')),
                                            );
                                            return;
                                          }
                                          await doc.reference.delete();
                                        },
                                      ),
                                    );
                                  }),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Close'),
                ),
              ],
            ),
          );
        },
      ),
    );
    mainController.dispose();
    subController.dispose();
    nameControllerForCategory.dispose();
  }

// ============================================================
// ADD / EDIT BOOK DIALOG
// ============================================================

  Future<void> _showBookDialog({
    QueryDocumentSnapshot<Map<String, dynamic>>? document,
    Map<String, dynamic>? existingData,
  }) async {
    final bool isEditing = document != null;

    final nameController = TextEditingController(
      text: existingData?['name']?.toString() ?? '',
    );
    final authorController = TextEditingController(
      text: existingData?['author']?.toString() ?? '',
    );
    final priceController = TextEditingController(
      text: existingData?['price']?.toString() ?? '',
    );
    final stockController = TextEditingController(
      text: existingData?['stock']?.toString() ?? '',
    );

    final List<XFile?> selectedImageFiles = <XFile?>[null, null, null];
    final List<dynamic> currentImages = <dynamic>[
      existingData?['image1'],
      existingData?['image2'],
      existingData?['image3'],
    ];
    final String legacyImageUrl = existingData?['imageUrl']?.toString() ?? '';
    final List<bool> removeImages = <bool>[false, false, false];
    bool uploadingImage = false;

    final savedCategoryDocs = await categorySettings.get();
    final savedCategoryData =
    savedCategoryDocs.docs.map((doc) => doc.data()).toList();
    final dynamicMainCategories = <String>{
      ...mainCategories,
      ...savedCategoryData
          .where((item) => item['type'] == 'main')
          .map((item) => (item['name'] ?? '').toString().trim())
          .where((name) => name.isNotEmpty),
    }.toList();

    final dynamicSubCategories = <String, List<String>>{
      for (final entry in subCategories.entries)
        entry.key: List<String>.from(entry.value),
    };
    for (final item
    in savedCategoryData.where((item) => item['type'] == 'sub')) {
      final parent = (item['parent'] ?? '').toString().trim();
      final name = (item['name'] ?? '').toString().trim();
      if (parent.isNotEmpty && name.isNotEmpty) {
        dynamicSubCategories.putIfAbsent(parent, () => <String>[]);
        if (!dynamicSubCategories[parent]!.contains(name)) {
          dynamicSubCategories[parent]!.add(name);
        }
      }
    }

    String selectedMainCategory = existingData?['mainCategory']?.toString() ??
        dynamicMainCategories.first;

    if (!dynamicMainCategories.contains(selectedMainCategory)) {
      dynamicMainCategories.add(selectedMainCategory);
    }

    final initialSubs =
        dynamicSubCategories[selectedMainCategory] ?? const <String>[];

    String? selectedSubCategory = existingData?['subCategory']?.toString();

    if (initialSubs.isEmpty) {
      selectedSubCategory = null;
    } else if (!initialSubs.contains(selectedSubCategory)) {
      selectedSubCategory = initialSubs.first;
    }

    bool customBook = isEditing;
    String? selectedPresetName;

    List<Map<String, dynamic>> booksForSelection() {
      final preset = _presetBooks().where((book) {
        return book['mainCategory'] == selectedMainCategory &&
            (book['subCategory'] ?? '') == (selectedSubCategory ?? '');
      }).toList();
      for (final item
      in savedCategoryData.where((item) => item['type'] == 'book')) {
        if (item['mainCategory'] == selectedMainCategory &&
            (item['subCategory'] ?? '') == (selectedSubCategory ?? '')) {
          final name = (item['name'] ?? '').toString().trim();
          if (name.isNotEmpty && !preset.any((book) => book['name'] == name)) {
            preset.add({
              'name': name,
              'mainCategory': selectedMainCategory,
              'subCategory': selectedSubCategory ?? '',
              'price': (item['price'] as num?) ?? 0,
            });
          }
        }
      }
      return preset;
    }

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final currentSubs =
              dynamicSubCategories[selectedMainCategory] ?? const <String>[];
          final presetBooks = booksForSelection();

          void clearBookSelection() {
            selectedPresetName = null;
            nameController.clear();
            priceController.clear();
          }

          return AlertDialog(
            backgroundColor: cardColor,
            title: Text(
              isEditing ? 'Edit Book' : 'Add New Book',
              style: const TextStyle(
                color: white,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: SizedBox(
              width: MediaQuery.sizeOf(dialogContext).width * 0.82,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value:
                      dynamicMainCategories.contains(selectedMainCategory)
                          ? selectedMainCategory
                          : dynamicMainCategories.first,
                      isExpanded: true,
                      dropdownColor: cardColor,
                      style: const TextStyle(color: white),
                      decoration: InputDecoration(
                        labelText: 'Main Category',
                        labelStyle: const TextStyle(color: muted),
                        prefixIcon:
                        const Icon(Icons.category_outlined, color: cyan),
                        filled: true,
                        fillColor: fieldColor,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: borderColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: cyan),
                        ),
                      ),
                      items: [
                        ...dynamicMainCategories
                            .map((item) => DropdownMenuItem<String>(
                          value: item,
                          child: Text(item,
                              overflow: TextOverflow.ellipsis),
                        )),
                        const DropdownMenuItem<String>(
                          value: '__ADD_NEW_CATEGORY__',
                          child: Text('+ Add New Category'),
                        ),
                      ],
                      onChanged: (value) async {
                        if (value == null) return;
                        if (value == '__ADD_NEW_CATEGORY__') {
                          final controller = TextEditingController();
                          final name = await showDialog<String>(
                            context: dialogContext,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: cardColor,
                              title: const Text('Add New Category',
                                  style: TextStyle(color: white)),
                              content: TextField(
                                controller: controller,
                                autofocus: true,
                                style: const TextStyle(color: white),
                                decoration: const InputDecoration(
                                  labelText: 'Category Name',
                                  labelStyle: TextStyle(color: muted),
                                ),
                              ),
                              actions: [
                                TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text('Cancel')),
                                ElevatedButton(
                                    onPressed: () => Navigator.pop(
                                        ctx, controller.text.trim()),
                                    child: const Text('Save')),
                              ],
                            ),
                          );
                          controller.dispose();
                          if (name == null || name.trim().isEmpty) {
                            setDialogState(() {});
                            return;
                          }
                          final cleanName = name.trim();
                          if (dynamicMainCategories.any((item) =>
                          item.toLowerCase() == cleanName.toLowerCase())) {
                            if (mounted)
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Category already exists')),
                              );
                            setDialogState(() {});
                            return;
                          }
                          try {
                            await categorySettings.add({
                              'type': 'main',
                              'name': cleanName,
                              'createdAt': FieldValue.serverTimestamp(),
                            });
                            dynamicMainCategories.add(cleanName);
                            dynamicSubCategories.putIfAbsent(
                                cleanName, () => <String>[]);
                            setDialogState(() {
                              selectedMainCategory = cleanName;
                              selectedSubCategory = null;
                              customBook = false;
                              clearBookSelection();
                            });
                          } catch (e) {
                            if (mounted)
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content:
                                    Text('Could not save category: $e')),
                              );
                          }
                          return;
                        }
                        setDialogState(() {
                          selectedMainCategory = value;
                          final subs =
                              dynamicSubCategories[value] ?? const <String>[];
                          selectedSubCategory =
                          subs.isEmpty ? null : subs.first;
                          if (!isEditing) customBook = false;
                          clearBookSelection();
                        });
                      },
                    ),
                    if (currentSubs.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _dialogDropdown(
                        label: 'Sub Category / Class',
                        icon: Icons.account_tree_outlined,
                        value: selectedSubCategory,
                        items: currentSubs,
                        onChanged: (value) {
                          setDialogState(() {
                            selectedSubCategory = value;

                            if (!isEditing) {
                              customBook = false;
                            }

                            clearBookSelection();
                          });
                        },
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (!customBook && presetBooks.isNotEmpty)
                      DropdownButtonFormField<String>(
                        value: selectedPresetName,
                        isExpanded: true,
                        dropdownColor: cardColor,
                        style: const TextStyle(color: white),
                        decoration: InputDecoration(
                          labelText: 'Book Name',
                          labelStyle: const TextStyle(color: muted),
                          prefixIcon: const Icon(
                            Icons.menu_book_rounded,
                            color: cyan,
                          ),
                          filled: true,
                          fillColor: fieldColor,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: borderColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: cyan),
                          ),
                        ),
                        hint: const Text(
                          'Select Book',
                          style: TextStyle(color: muted),
                        ),
                        items: [
                          ...presetBooks.map(
                                (book) {
                              final String itemName = book['name'].toString();
                              final bool isSavedCustomName = true;

                              return DropdownMenuItem<String>(
                                value: itemName,
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        itemName,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (isSavedCustomName)
                                      IconButton(
                                        tooltip: 'Delete this saved book name',
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 34,
                                          minHeight: 34,
                                        ),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: red,
                                          size: 19,
                                        ),
                                        onPressed: () async {
                                          final bool? confirm =
                                          await showDialog<bool>(
                                            context: dialogContext,
                                            builder: (confirmContext) =>
                                                AlertDialog(
                                                  backgroundColor: cardColor,
                                                  title: const Text(
                                                    'Delete Book Name?',
                                                    style: TextStyle(color: white),
                                                  ),
                                                  content: Text(
                                                    'Do you want to delete "$itemName" from this Book Name list?',
                                                    style: const TextStyle(
                                                        color: muted),
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () => Navigator.of(
                                                          confirmContext)
                                                          .pop(false),
                                                      child: const Text('Cancel'),
                                                    ),
                                                    ElevatedButton.icon(
                                                      onPressed: () => Navigator.of(
                                                          confirmContext)
                                                          .pop(true),
                                                      style:
                                                      ElevatedButton.styleFrom(
                                                        backgroundColor: red,
                                                        foregroundColor:
                                                        Colors.white,
                                                      ),
                                                      icon: const Icon(
                                                          Icons.delete_outline),
                                                      label: const Text('Delete'),
                                                    ),
                                                  ],
                                                ),
                                          );
                                          if (confirm != true) return;

                                          try {
                                            final savedDocs =
                                            await categorySettings
                                                .where('type',
                                                isEqualTo: 'book')
                                                .get();
                                            final matchingDocs =
                                            savedDocs.docs.where((doc) {
                                              final data = doc.data();
                                              return data['mainCategory'] ==
                                                  selectedMainCategory &&
                                                  (data['subCategory'] ?? '') ==
                                                      (selectedSubCategory ??
                                                          '') &&
                                                  (data['name'] ?? '')
                                                      .toString() ==
                                                      itemName;
                                            }).toList();

                                            final used = await books
                                                .where('name',
                                                isEqualTo: itemName)
                                                .limit(1)
                                                .get();

                                            if (used.docs.isNotEmpty) {
                                              if (mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'This name is used by an existing book and cannot be deleted.',
                                                    ),
                                                  ),
                                                );
                                              }
                                              return;
                                            }

                                            for (final savedDoc
                                            in matchingDocs) {
                                              await savedDoc.reference.delete();
                                            }

                                            final bool isPresetName =
                                            _presetBooks().any((book) =>
                                            book['mainCategory'] ==
                                                selectedMainCategory &&
                                                (book['subCategory'] ??
                                                    '') ==
                                                    (selectedSubCategory ??
                                                        '') &&
                                                book['name'].toString() ==
                                                    itemName);

                                            if (isPresetName) {
                                              await categorySettings.add({
                                                'type': 'deleted_book_name',
                                                'name': itemName,
                                                'mainCategory':
                                                selectedMainCategory,
                                                'subCategory':
                                                selectedSubCategory ?? '',
                                                'createdAt': FieldValue
                                                    .serverTimestamp(),
                                              });
                                            }

                                            savedCategoryData.removeWhere((item) =>
                                            (item['type'] == 'book' ||
                                                item['type'] ==
                                                    'deleted_book_name') &&
                                                item['mainCategory'] ==
                                                    selectedMainCategory &&
                                                (item['subCategory'] ?? '') ==
                                                    (selectedSubCategory ??
                                                        '') &&
                                                (item['name'] ?? '')
                                                    .toString() ==
                                                    itemName);
                                            if (isPresetName) {
                                              savedCategoryData.add({
                                                'type': 'deleted_book_name',
                                                'name': itemName,
                                                'mainCategory':
                                                selectedMainCategory,
                                                'subCategory':
                                                selectedSubCategory ?? '',
                                              });
                                            }

                                            setDialogState(() {
                                              if (selectedPresetName ==
                                                  itemName) {
                                                selectedPresetName = null;
                                                nameController.clear();
                                                priceController.clear();
                                              }
                                            });

                                            if (mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                    content: Text(
                                                        'Book name deleted')),
                                              );
                                            }
                                          } catch (e) {
                                            if (mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                    content: Text(
                                                        'Could not delete book name: $e')),
                                              );
                                            }
                                          }
                                        },
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const DropdownMenuItem<String>(
                            value: '__CUSTOM_BOOK__',
                            child: Text('+ Add Books'),
                          ),
                        ],
                        onChanged: (value) async {
                          if (value == '__CUSTOM_BOOK__') {
                            final managerController = TextEditingController();
                            try {
                              await showDialog<void>(
                                context: dialogContext,
                                builder: (managerContext) => StatefulBuilder(
                                  builder: (managerContext, setManagerState) =>
                                      AlertDialog(
                                        backgroundColor: cardColor,
                                        title: const Text('Add Books',
                                            style: TextStyle(color: white)),
                                        content: SizedBox(
                                          width: 480,
                                          child: StreamBuilder<
                                              QuerySnapshot<Map<String, dynamic>>>(
                                            stream: categorySettings
                                                .where('type', isEqualTo: 'book')
                                                .snapshots(),
                                            builder:
                                                (managerContext, nameSnapshot) {
                                              final entries =
                                              (nameSnapshot.data?.docs ?? [])
                                                  .where((doc) {
                                                final d = doc.data();
                                                return d['mainCategory'] ==
                                                    selectedMainCategory &&
                                                    (d['subCategory'] ?? '') ==
                                                        (selectedSubCategory ?? '');
                                              }).toList();
                                              return SingleChildScrollView(
                                                child: Column(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    TextField(
                                                      controller: managerController,
                                                      style: const TextStyle(
                                                          color: white),
                                                      decoration:
                                                      const InputDecoration(
                                                        labelText: 'Book Name',
                                                        labelStyle:
                                                        TextStyle(color: muted),
                                                      ),
                                                    ),
                                                    const SizedBox(height: 8),
                                                    SizedBox(
                                                      width: double.infinity,
                                                      child: ElevatedButton.icon(
                                                        onPressed: () async {
                                                          final newName =
                                                          managerController.text
                                                              .trim();
                                                          if (newName.isEmpty)
                                                            return;
                                                          final duplicate =
                                                          entries.any((doc) =>
                                                          (doc.data()['name'] ??
                                                              '')
                                                              .toString()
                                                              .toLowerCase() ==
                                                              newName
                                                                  .toLowerCase());
                                                          final presetDuplicate = _presetBooks().any((b) =>
                                                          b['mainCategory'] ==
                                                              selectedMainCategory &&
                                                              (b['subCategory'] ??
                                                                  '') ==
                                                                  (selectedSubCategory ??
                                                                      '') &&
                                                              b['name']
                                                                  .toString()
                                                                  .toLowerCase() ==
                                                                  newName
                                                                      .toLowerCase());
                                                          if (duplicate ||
                                                              presetDuplicate) {
                                                            ScaffoldMessenger.of(
                                                                context)
                                                                .showSnackBar(
                                                              const SnackBar(
                                                                  content: Text(
                                                                      'Book name already exists')),
                                                            );
                                                            return;
                                                          }
                                                          await categorySettings
                                                              .add({
                                                            'type': 'book',
                                                            'name': newName,
                                                            'mainCategory':
                                                            selectedMainCategory,
                                                            'subCategory':
                                                            selectedSubCategory ??
                                                                '',
                                                            'price': 0,
                                                            'createdAt': FieldValue
                                                                .serverTimestamp(),
                                                          });
                                                          managerController.clear();
                                                          if (mounted)
                                                            ScaffoldMessenger.of(
                                                                context)
                                                                .showSnackBar(
                                                              const SnackBar(
                                                                  content: Text(
                                                                      'Book name saved')),
                                                            );
                                                          setManagerState(() {});
                                                        },
                                                        icon: const Icon(Icons.add),
                                                        label: const Text(
                                                            'Save Book Name'),
                                                      ),
                                                    ),
                                                    const Divider(
                                                        color: borderColor),
                                                    ...entries.map((entry) {
                                                      final currentName =
                                                      (entry.data()['name'] ??
                                                          '')
                                                          .toString();
                                                      return ListTile(
                                                        dense: true,
                                                        title: Text(currentName,
                                                            style: const TextStyle(
                                                                color: white)),
                                                        trailing: Row(
                                                          mainAxisSize:
                                                          MainAxisSize.min,
                                                          children: [
                                                            IconButton(
                                                              tooltip:
                                                              'Edit book name',
                                                              icon: const Icon(
                                                                  Icons
                                                                      .edit_outlined,
                                                                  color: cyan),
                                                              onPressed: () async {
                                                                final editController =
                                                                TextEditingController(
                                                                    text:
                                                                    currentName);
                                                                final edited =
                                                                await showDialog<
                                                                    String>(
                                                                  context:
                                                                  managerContext,
                                                                  builder:
                                                                      (editContext) =>
                                                                      AlertDialog(
                                                                        backgroundColor:
                                                                        cardColor,
                                                                        title: const Text(
                                                                            'Edit Book Name',
                                                                            style: TextStyle(
                                                                                color:
                                                                                white)),
                                                                        content: TextField(
                                                                            controller:
                                                                            editController,
                                                                            autofocus:
                                                                            true,
                                                                            style: const TextStyle(
                                                                                color:
                                                                                white),
                                                                            decoration: const InputDecoration(
                                                                                labelText:
                                                                                'Book Name')),
                                                                        actions: [
                                                                          TextButton(
                                                                              onPressed: () =>
                                                                                  Navigator.pop(
                                                                                      editContext),
                                                                              child: const Text(
                                                                                  'Cancel')),
                                                                          ElevatedButton(
                                                                              onPressed: () => Navigator.pop(
                                                                                  editContext,
                                                                                  editController
                                                                                      .text
                                                                                      .trim()),
                                                                              child: const Text(
                                                                                  'Save')),
                                                                        ],
                                                                      ),
                                                                );
                                                                editController
                                                                    .dispose();
                                                                if (edited ==
                                                                    null ||
                                                                    edited.isEmpty)
                                                                  return;
                                                                final duplicate = entries.any((d) =>
                                                                d.id !=
                                                                    entry.id &&
                                                                    (d.data()['name'] ??
                                                                        '')
                                                                        .toString()
                                                                        .toLowerCase() ==
                                                                        edited
                                                                            .toLowerCase());
                                                                if (duplicate) {
                                                                  ScaffoldMessenger
                                                                      .of(context)
                                                                      .showSnackBar(
                                                                    const SnackBar(
                                                                        content: Text(
                                                                            'Book name already exists')),
                                                                  );
                                                                  return;
                                                                }
                                                                await entry
                                                                    .reference
                                                                    .update({
                                                                  'name': edited,
                                                                  'updatedAt':
                                                                  FieldValue
                                                                      .serverTimestamp()
                                                                });
                                                                setManagerState(
                                                                        () {});
                                                              },
                                                            ),
                                                            IconButton(
                                                              tooltip:
                                                              'Delete book name',
                                                              icon: const Icon(
                                                                  Icons
                                                                      .delete_outline,
                                                                  color: red),
                                                              onPressed: () async {
                                                                final used = await books
                                                                    .where('name',
                                                                    isEqualTo:
                                                                    currentName)
                                                                    .limit(1)
                                                                    .get();
                                                                if (used.docs
                                                                    .isNotEmpty) {
                                                                  if (mounted)
                                                                    ScaffoldMessenger.of(
                                                                        context)
                                                                        .showSnackBar(
                                                                      const SnackBar(
                                                                          content: Text(
                                                                              'This name is used by an existing book; it cannot be deleted yet.')),
                                                                    );
                                                                  return;
                                                                }
                                                                final confirm =
                                                                await showDialog<
                                                                    bool>(
                                                                  context:
                                                                  managerContext,
                                                                  builder:
                                                                      (confirmContext) =>
                                                                      AlertDialog(
                                                                        backgroundColor:
                                                                        cardColor,
                                                                        title: const Text(
                                                                            'Delete Book Name?',
                                                                            style: TextStyle(
                                                                                color:
                                                                                white)),
                                                                        content: Text(
                                                                            'Delete "$currentName" from the saved names?',
                                                                            style: const TextStyle(
                                                                                color:
                                                                                muted)),
                                                                        actions: [
                                                                          TextButton(
                                                                              onPressed: () => Navigator.pop(
                                                                                  confirmContext,
                                                                                  false),
                                                                              child: const Text(
                                                                                  'Cancel')),
                                                                          ElevatedButton(
                                                                              onPressed: () => Navigator.pop(
                                                                                  confirmContext,
                                                                                  true),
                                                                              child: const Text(
                                                                                  'Delete')),
                                                                        ],
                                                                      ),
                                                                );
                                                                if (confirm == true)
                                                                  await entry
                                                                      .reference
                                                                      .delete();
                                                                setManagerState(
                                                                        () {});
                                                              },
                                                            ),
                                                          ],
                                                        ),
                                                      );
                                                    }),
                                                  ],
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(managerContext),
                                              child: const Text('Close'))
                                        ],
                                      ),
                                ),
                              );
                            } finally {
                              managerController.dispose();
                            }
                            final refreshed = await categorySettings
                                .where('type', isEqualTo: 'book')
                                .get();
                            savedCategoryData.removeWhere((item) =>
                            item['type'] == 'book' &&
                                item['mainCategory'] == selectedMainCategory &&
                                (item['subCategory'] ?? '') ==
                                    (selectedSubCategory ?? ''));
                            savedCategoryData.addAll(refreshed.docs
                                .map((doc) => doc.data())
                                .where((item) =>
                            item['mainCategory'] ==
                                selectedMainCategory &&
                                (item['subCategory'] ?? '') ==
                                    (selectedSubCategory ?? '')));
                            setDialogState(() {
                              customBook = true;
                              selectedPresetName = null;
                              nameController.clear();
                              priceController.clear();
                            });
                            return;
                          }

                          setDialogState(() {
                            selectedPresetName = value;
                            final selectedBook = presetBooks.firstWhere(
                                  (book) => book['name'].toString() == value,
                            );
                            nameController.text =
                                selectedBook['name'].toString();
                            final num price =
                                selectedBook['price'] as num? ?? 0;
                            priceController.text =
                            price.toDouble() == price.toInt().toDouble()
                                ? price.toInt().toString()
                                : price.toString();
                          });
                        },
                      )
                    else
                      _dialogField(
                        controller: nameController,
                        label: 'Book Name',
                        icon: Icons.menu_book_rounded,
                      ),
                    if (customBook && !isEditing) ...[
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () {
                            setDialogState(() {
                              customBook = false;
                              clearBookSelection();
                            });
                          },
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            size: 17,
                          ),
                          label: const Text('Select from book list'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    _dialogField(
                      controller: authorController,
                      label: 'Author',
                      icon: Icons.person_outline,
                    ),
                    const SizedBox(height: 14),
                    _dialogField(
                      controller: priceController,
                      label: 'Price',
                      icon: Icons.currency_rupee,
                      number: true,
                    ),
                    const SizedBox(height: 14),
                    _dialogField(
                      controller: stockController,
                      label: 'Stock',
                      icon: Icons.inventory_2_outlined,
                      number: true,
                    ),
                    const SizedBox(height: 18),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Book Images (up to 3)',
                        style: TextStyle(
                          color: white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: fieldColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 2),
                          Row(
                            children: List.generate(3, (index) {
                              final selected = selectedImageFiles[index];
                              final current = currentImages[index];
                              final hasCurrent = current != null ||
                                  (index == 0 &&
                                      legacyImageUrl.trim().isNotEmpty);

                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: index == 2 ? 0 : 10,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Image ${index + 1}',
                                        style: const TextStyle(
                                          color: white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 7),
                                      Container(
                                        height: 150,
                                        width: double.infinity,
                                        clipBehavior: Clip.antiAlias,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                          BorderRadius.circular(9),
                                          color: cardLight,
                                          border: Border.all(
                                            color: borderColor,
                                          ),
                                        ),
                                        child: selected != null
                                            ? FutureBuilder<Uint8List>(
                                          future: selected.readAsBytes(),
                                          builder: (context, snapshot) {
                                            if (!snapshot.hasData) {
                                              return const Center(
                                                child:
                                                CircularProgressIndicator(
                                                  color: cyan,
                                                  strokeWidth: 2,
                                                ),
                                              );
                                            }
                                            return Image.memory(
                                              snapshot.data!,
                                              fit: BoxFit.cover,
                                            );
                                          },
                                        )
                                            : (!removeImages[index] &&
                                            hasCurrent
                                            ? _bookImage(
                                          current,
                                          legacyUrl: index == 0
                                              ? legacyImageUrl
                                              : '',
                                          width: double.infinity,
                                          height: 150,
                                        )
                                            : const Center(
                                          child: Icon(
                                            Icons.image_outlined,
                                            color: muted,
                                            size: 34,
                                          ),
                                        )),
                                      ),
                                      const SizedBox(height: 7),
                                      SizedBox(
                                        width: double.infinity,
                                        child: OutlinedButton.icon(
                                          onPressed: uploadingImage
                                              ? null
                                              : () async {
                                            final file = await openFile(
                                              acceptedTypeGroups: [
                                                const XTypeGroup(
                                                  label: 'Book Images',
                                                  extensions: [
                                                    'jpg',
                                                    'jpeg',
                                                    'png',
                                                    'webp'
                                                  ],
                                                ),
                                              ],
                                            );
                                            if (file == null) return;
                                            setDialogState(() {
                                              selectedImageFiles[index] =
                                                  file;
                                              removeImages[index] = false;
                                            });
                                          },
                                          icon: const Icon(
                                            Icons.upload_rounded,
                                            size: 16,
                                          ),
                                          label: Text(
                                            selected != null || hasCurrent
                                                ? 'Change'
                                                : 'Choose',
                                          ),
                                        ),
                                      ),
                                      if (selected != null || hasCurrent)
                                        SizedBox(
                                          width: double.infinity,
                                          child: TextButton.icon(
                                            onPressed: uploadingImage
                                                ? null
                                                : () {
                                              setDialogState(() {
                                                selectedImageFiles[
                                                index] = null;
                                                removeImages[index] =
                                                true;
                                              });
                                            },
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              color: red,
                                              size: 16,
                                            ),
                                            label: const Text(
                                              'Remove',
                                              style: TextStyle(color: red),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  if (nameController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please select or enter book name'),
                      ),
                    );
                    return;
                  }

                  final data = <String, dynamic>{
                    'name': nameController.text.trim(),
                    'author': authorController.text.trim(),
                    'mainCategory': selectedMainCategory,
                    'subCategory': selectedSubCategory ?? '',
                    'price': double.tryParse(priceController.text.trim()) ?? 0,
                    'stock': int.tryParse(stockController.text.trim()) ?? 0,
                    'updatedAt': FieldValue.serverTimestamp(),
                  };

                  try {
                    uploadingImage =
                        selectedImageFiles.any((file) => file != null);
                    setDialogState(() {});

                    final DocumentReference<Map<String, dynamic>> bookRef =
                    isEditing ? document.reference : books.doc();

                    if (!isEditing) {
                      data['createdAt'] = FieldValue.serverTimestamp();
                    }

// Prepare up to 3 compressed images locally.
// Store as Base64 strings for consistent Firestore decoding across platforms.
                    for (int index = 0; index < 3; index++) {
                      final file = selectedImageFiles[index];

                      if (file != null) {
                        final bytes = await _prepareBookImage(file);
                        data['image${index + 1}'] = base64Encode(bytes);
                      } else if (removeImages[index]) {
                        data['image${index + 1}'] = FieldValue.delete();
                      }
                    }

// Remove the legacy Storage URL field when a new
// 3-image record is saved. Existing legacy records
// without changes remain readable.
                    data['imageUrl'] = FieldValue.delete();

                    await bookRef.set(data, SetOptions(merge: true));

// Keep newly entered book names available in the same dropdown next time.
                    if (!isEditing && customBook) {
                      final reusableName = nameController.text.trim();
                      final reusableExists = savedCategoryData.any((item) =>
                      item['type'] == 'book' &&
                          item['mainCategory'] == selectedMainCategory &&
                          (item['subCategory'] ?? '') ==
                              (selectedSubCategory ?? '') &&
                          (item['name'] ?? '').toString().toLowerCase() ==
                              reusableName.toLowerCase());
                      if (!reusableExists) {
                        await categorySettings.add({
                          'type': 'book',
                          'name': reusableName,
                          'mainCategory': selectedMainCategory,
                          'subCategory': selectedSubCategory ?? '',
                          'price':
                          double.tryParse(priceController.text.trim()) ?? 0,
                          'createdAt': FieldValue.serverTimestamp(),
                        });
                      }
                    }

                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }

                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isEditing
                                ? 'Book updated successfully'
                                : 'Book added successfully',
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    uploadingImage = false;
                    if (dialogContext.mounted) {
                      setDialogState(() {});
                    }

                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error: $e'),
                        ),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: cyan,
                  foregroundColor: const Color(0xFF00131F),
                ),
                icon: Icon(isEditing ? Icons.save_outlined : Icons.add),
                label: Text(isEditing ? 'Save Changes' : 'Add Book'),
              ),
            ],
          );
        },
      ),
    );

    nameController.dispose();
    authorController.dispose();
    priceController.dispose();
    stockController.dispose();
  }

  Widget _dialogDropdown({
    required String label,
    required IconData icon,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      dropdownColor: cardColor,
      style: const TextStyle(color: white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: muted),
        prefixIcon: Icon(icon, color: cyan),
        filled: true,
        fillColor: fieldColor,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: cyan),
        ),
      ),
      items: items
          .map((item) => DropdownMenuItem<String>(
        value: item,
        child: Text(item, overflow: TextOverflow.ellipsis),
      ))
          .toList(),
      onChanged: onChanged,
    );
  }

// ============================================================
// DIALOG FIELD
// ============================================================

  Widget _dialogField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool number = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      style: const TextStyle(color: white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: muted),
        prefixIcon: Icon(icon, color: cyan),
        filled: true,
        fillColor: fieldColor,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: cyan),
        ),
      ),
    );
  }

// ============================================================
// BOOK IMAGE DELETE
// ============================================================
//
// Images live inside the Firestore book document, so deleting a
// book automatically removes its images. No Storage delete is needed.
//
  Future<void> _deleteBookImage(Map<String, dynamic> data) async {
// Kept for compatibility with the existing delete flow.
// Firestore document deletion removes image1/image2/image3 with it.
  }

// ============================================================
// DELETE SELECTED BOOKS
// ============================================================

  Future<void> _deleteSelectedBooks() async {
    if (selectedBookIds.isEmpty) return;

    final int count = selectedBookIds.length;

    final bool? shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: red),
              SizedBox(width: 10),
              Text(
                'Delete Selected Books?',
                style: TextStyle(color: white, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to permanently delete '
                '$count selected ${count == 1 ? 'book' : 'books'}?',
            style: const TextStyle(color: muted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel', style: TextStyle(color: muted)),
            ),
            ElevatedButton.icon(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: red,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Delete Selected'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) return;

    setState(() {
      isDeletingSelected = true;
    });

    try {
      final List<String> idsToDelete = selectedBookIds.toList();
      const int batchSize = 450;

      for (int start = 0; start < idsToDelete.length; start += batchSize) {
        final int end = (start + batchSize < idsToDelete.length)
            ? start + batchSize
            : idsToDelete.length;
        final List<String> currentIds = idsToDelete.sublist(start, end);
        final WriteBatch batch = FirebaseFirestore.instance.batch();

        for (final String id in currentIds) {
          final doc = await books.doc(id).get();
          if (doc.exists) {
            await _deleteBookImage(doc.data() ?? <String, dynamic>{});
          }
          batch.delete(books.doc(id));
        }
        await batch.commit();
      }

      if (!mounted) return;

      setState(() {
        selectedBookIds.clear();
        isDeletingSelected = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '$count ${count == 1 ? 'book' : 'books'} deleted successfully'),
          backgroundColor: const Color(0xFF0A6C7A),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isDeletingSelected = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Delete failed: $e'),
          backgroundColor: const Color(0xFF8B2635),
        ),
      );
    }
  }

// ============================================================
// DELETE SINGLE BOOK
// ============================================================

  Future<void> _confirmDelete(
      QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) async {
    final String bookName = (document.data()['name'] ?? 'this book').toString();

    final bool? shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Text(
            'Delete Book?',
            style: TextStyle(color: white, fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Are you sure you want to permanently delete "$bookName"?',
            style: const TextStyle(color: muted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel', style: TextStyle(color: muted)),
            ),
            ElevatedButton.icon(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: red,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true) {
      try {
        await _deleteBookImage(document.data());
        await document.reference.delete();
        if (!mounted) return;

        setState(() {
          selectedBookIds.remove(document.id);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Book deleted successfully'),
          ),
        );
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Delete failed: $e'),
            ),
          );
        }
      }
    }
  }

// ============================================================
// SCROLL TO TOP
// ============================================================

  void _scrollBooksToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (booksScrollController.hasClients) {
        booksScrollController.jumpTo(0);
      }
    });
  }

// ============================================================
// ERROR
// ============================================================

  Widget _buildError(String error) {
    return Container(
      color: Colors.transparent,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(30),
      child: Text(
        'Error loading books:\n$error',
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.redAccent,
          fontSize: 16,
        ),
      ),
    );
  }

// ============================================================
// HELPERS
// ============================================================

  int _getInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  num _getNum(dynamic value) {
    if (value is num) return value;
    return num.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatNumber(int value) {
    final String text = value.toString();
    final StringBuffer buffer = StringBuffer();

    for (int i = 0; i < text.length; i++) {
      final int positionFromEnd = text.length - i;
      buffer.write(text[i]);

      if (positionFromEnd > 1 && positionFromEnd % 3 == 1) {
        buffer.write(',');
      }
    }
    return buffer.toString();
  }
}
