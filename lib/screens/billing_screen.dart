import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/bill_item.dart';
import '../widgets/premium_ui.dart';


/// Render Malayalam text with Flutter's text engine (which shapes Malayalam
/// conjuncts correctly) and embed it as a transparent PNG in the PDF.
Future<Uint8List?> _renderMalayalamTextForPdf(
    String text, {
      double fontSize = 9,
    }) async {
  if (!RegExp(r'[\u0D00-\u0D7F]').hasMatch(text)) return null;

  const rasterScale = 3.0;
  final textPainter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'NotoSansMalayalam',
        fontSize: fontSize * rasterScale,
        color: const Color(0xFF111111),
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 3,
  )..layout(maxWidth: 3600);

  final width = (textPainter.width.ceil() + 24).clamp(1, 3600).toInt();
  final height = (textPainter.height.ceil() + 18).clamp(1, 720).toInt();
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  textPainter.paint(canvas, const Offset(12, 9));

  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();

  return byteData?.buffer.asUint8List();
}

class BillingScreen extends StatefulWidget {
  final String? orderId;

  const BillingScreen({
    super.key,
    this.orderId,
  });

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
// ============================================================
// COLORS
// ============================================================

  static const Color background = Color(0xFFF5FAFC);
  static const Color cardColor = Color(0xFFFFFFFF);
  static const Color fieldColor = Color(0xFFF5FAFC);
  static const Color borderColor = Color(0xFFD8EAF0);
  static const Color cyan = Color(0xFF08AEBB);
  static const Color textWhite = Color(0xFF10233F);
  static const Color textMuted = Color(0xFF607589);

// ============================================================
// CONTROLLERS
// ============================================================

  final TextEditingController customerController = TextEditingController();

  final TextEditingController mobileController = TextEditingController();

  final TextEditingController searchController = TextEditingController();
  final FocusNode searchFocusNode = FocusNode();

  final TextEditingController discountController =
  TextEditingController(text: '0');

  final TextEditingController gstController = TextEditingController(text: '0');

  final TextEditingController notesController = TextEditingController();
  final TextEditingController pdfFileNameController = TextEditingController();

  final ScrollController _invoiceItemsScrollController = ScrollController();

// ============================================================
// SELECTED BOOK
// ============================================================

  String? selectedBookId;
  String selectedBookName = '';
  String selectedAuthor = '';

  double selectedPrice = 0;
  int selectedStock = 0;
  int selectedQty = 1;

  bool isSaving = false;
  bool isPrinting = false;

  final List<BillItem> billItems = [];

  String billNumber = '';
  String? _sourceOrderId;

// ============================================================
// TOTALS
// ============================================================

  double get subTotal {
    return billItems.fold(
      0,
          (sum, item) => sum + item.total,
    );
  }

  int get totalQty {
    return billItems.fold(
      0,
          (sum, item) => sum + item.qty,
    );
  }

  double get discountPercent {
    return double.tryParse(discountController.text.trim()) ?? 0;
  }

  double get gstPercent {
    return double.tryParse(gstController.text.trim()) ?? 0;
  }

  double get discountAmount {
    return subTotal * discountPercent / 100;
  }

  double get amountAfterDiscount {
    return subTotal - discountAmount;
  }

  double get gstAmount {
    return amountAfterDiscount * gstPercent / 100;
  }

  double get grandTotal {
    return amountAfterDiscount + gstAmount;
  }

// ============================================================
// INIT
// ============================================================

  @override
  void initState() {
    super.initState();

    if (widget.orderId != null && widget.orderId!.trim().isNotEmpty) {
      _sourceOrderId = widget.orderId!.trim();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadBookOrder(widget.orderId!.trim());
      });
    } else {
      _generateBillNumber();
    }

    discountController.addListener(_refreshTotals);
    gstController.addListener(_refreshTotals);
    searchController.addListener(_refreshSearch);
  }

// Uses the same Firestore counter as customer orders, so every new
// standalone bill continues the MSU sequence without duplicate numbers.
  Future<void> _generateBillNumber() async {
    try {
      final counterReference = FirebaseFirestore.instance
          .collection('app_counters')
          .doc('book_order_sequence');

      final String nextNumber = await FirebaseFirestore.instance
          .runTransaction<String>((transaction) async {
        final snapshot = await transaction.get(counterReference);
        final int lastNumber = snapshot.exists
            ? ((snapshot.data()?['lastOrderNumber'] as num?)?.toInt() ?? 99)
            : 99;
        final int next = lastNumber + 1;

        transaction.set(
            counterReference,
            {
              'lastOrderNumber': next,
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true));

        return 'MSU${next.toString().padLeft(5, '0')}';
      });

      if (!mounted) return;
      setState(() {
        billNumber = nextNumber;
      });
    } catch (e) {
      if (mounted) {
        _showMessage('Unable to generate bill number: $e');
      }
    }
  }

  void _refreshTotals() {
    if (mounted) {
      setState(() {});
    }
  }

  void _refreshSearch() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    discountController.removeListener(_refreshTotals);
    gstController.removeListener(_refreshTotals);
    searchController.removeListener(_refreshSearch);

    customerController.dispose();
    mobileController.dispose();
    searchController.dispose();
    searchFocusNode.dispose();
    discountController.dispose();
    gstController.dispose();
    notesController.dispose();
    pdfFileNameController.dispose();
    _invoiceItemsScrollController.dispose();

    super.dispose();
  }

// ============================================================
// LOAD BOOK ORDER INTO BILLING
// ============================================================

  Future<void> _loadBookOrder(String orderId) async {
    try {
      final orderDoc = await FirebaseFirestore.instance
          .collection('book_orders')
          .doc(orderId)
          .get();

      if (!orderDoc.exists) {
        _showMessage('Book order not found');
        return;
      }

      final data = orderDoc.data() ?? <String, dynamic>{};
      final rawItems = data['items'];

      if (rawItems is! List || rawItems.isEmpty) {
        _showMessage('This order has no books');
        return;
      }

      final loadedItems = <BillItem>[];
      final booksSnapshot =
      await FirebaseFirestore.instance.collection('books').get();

      for (final rawItem in rawItems) {
        if (rawItem is! Map) continue;

        final item = Map<String, dynamic>.from(rawItem);

        final orderBookId = _firstNonEmpty([
          item['bookId'],
          item['id'],
          item['book_id'],
        ]);

        final orderBookName = _firstNonEmpty([
          item['name'],
          item['bookName'],
          item['book'],
        ]);

        final orderAuthor = _firstNonEmpty([
          item['author'],
          item['bookAuthor'],
        ]);

        final orderQty = _toInt(
          item['quantity'] ?? item['qty'],
          fallback: 1,
        );

        final orderPrice = _toDouble(
          item['price'] ?? item['unitPrice'],
        );

        QueryDocumentSnapshot<Map<String, dynamic>>? matchedBook;

        for (final bookDoc in booksSnapshot.docs) {
          final bookData = bookDoc.data();
          final firestoreName = (bookData['name'] ?? '').toString().trim();

          final idMatches = orderBookId.isNotEmpty && bookDoc.id == orderBookId;

          final nameMatches = orderBookName.isNotEmpty &&
              firestoreName.toLowerCase() == orderBookName.toLowerCase();

          if (idMatches || nameMatches) {
            matchedBook = bookDoc;
            break;
          }
        }

        String bookName = orderBookName;
        String author = orderAuthor;
        double price = orderPrice;
        int stock = orderQty;

        if (matchedBook != null) {
          final bookData = matchedBook.data();

          bookName = (bookData['name'] ?? orderBookName).toString();
          author = (bookData['author'] ?? orderAuthor).toString();

          final firestorePrice = _toDouble(bookData['price']);
          if (firestorePrice > 0) {
            price = firestorePrice;
          }

          stock = _toInt(
            bookData['stock'],
            fallback: orderQty,
          );
        }

        if (bookName.trim().isEmpty) {
          bookName = 'Book';
        }

        loadedItems.add(
          BillItem(
            bookName: bookName,
            author: author,
            price: price,
            stock: stock,
            qty: orderQty,
          ),
        );
      }

      if (loadedItems.isEmpty) {
        _showMessage('Unable to load books from this order');
        return;
      }

      if (!mounted) return;

      setState(() {
        customerController.text = _firstNonEmpty([
          data['customerName'],
          data['customer'],
          data['name'],
        ]);

        mobileController.text = _firstNonEmpty([
          data['phone'],
          data['mobile'],
          data['phoneNumber'],
        ]);

        final orderNumber = _firstNonEmpty([
          data['orderNumber'],
          data['orderNo'],
        ]);
        if (orderNumber.isNotEmpty) {
          billNumber = orderNumber;
        }

        final customerNote = _firstNonEmpty([
          data['notes'],
          data['note'],
        ]);

        final addressParts = [
          data['houseBuilding'],
          data['house'],
          data['building'],
          data['place'],
          data['postOffice'],
          data['district'],
          data['state'],
          data['pinCode'],
          data['pincode'],
        ]
            .where(
                (value) => value != null && value.toString().trim().isNotEmpty)
            .map((value) => value.toString().trim())
            .toList();

        final noteParts = <String>[
          if (orderNumber.isNotEmpty) 'Order: $orderNumber',
          if (addressParts.isNotEmpty) 'Address: ${addressParts.join(', ')}',
          if (customerNote.isNotEmpty) customerNote,
        ];

        notesController.text = noteParts.join('\n');

        billItems
          ..clear()
          ..addAll(loadedItems);

        _resetSelectedBook();
      });

      _showMessage('Book order loaded into Billing');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Unable to load book order: $e');
    }
  }

  String _firstNonEmpty(List<dynamic> values) {
    for (final value in values) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  int _toInt(dynamic value, {int fallback = 0}) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  double _toDouble(dynamic value, {double fallback = 0}) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

// ============================================================
// ADD ITEM
// ============================================================

  void addItem() {
    if (selectedBookId == null || selectedBookName.isEmpty) {
      _showMessage('Please select a book first');
      return;
    }

    if (selectedStock <= 0) {
      _showMessage('This book is out of stock');
      return;
    }

    if (selectedQty > selectedStock) {
      _showMessage(
        'Only $selectedStock books available in stock',
      );
      return;
    }

    final int existingIndex = billItems.indexWhere(
          (item) => item.bookName == selectedBookName,
    );

    if (existingIndex != -1) {
      final BillItem oldItem = billItems[existingIndex];
      final int newQty = oldItem.qty + selectedQty;

      if (newQty > selectedStock) {
        _showMessage(
          'Only $selectedStock books available in stock',
        );
        return;
      }

      setState(() {
        billItems[existingIndex] = BillItem(
          bookName: oldItem.bookName,
          author: oldItem.author,
          price: oldItem.price,
          stock: oldItem.stock,
          qty: newQty,
        );

        _resetSelectedBook();
      });

      _showMessage('Book quantity updated');
      return;
    }

    setState(() {
      billItems.add(
        BillItem(
          bookName: selectedBookName,
          author: selectedAuthor,
          price: selectedPrice,
          stock: selectedStock,
          qty: selectedQty,
        ),
      );

      _resetSelectedBook();
    });

    _showMessage('Book added to invoice');
  }

  void _resetSelectedBook() {
    selectedBookId = null;
    selectedBookName = '';
    selectedAuthor = '';
    selectedPrice = 0;
    selectedStock = 0;
    selectedQty = 1;
  }

// ============================================================
// EDIT INVOICE ITEM
// ============================================================

  Future<void> editInvoiceItem(int index) async {
    if (index < 0 || index >= billItems.length) return;
    final item = billItems[index];
    final nameController = TextEditingController(text: item.bookName);
    final authorController = TextEditingController(text: item.author);
    final priceController =
    TextEditingController(text: item.price.toStringAsFixed(2));
    final qtyController = TextEditingController(text: item.qty.toString());
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cardColor,
        title: Text(
          'Edit Invoice Item',
          style: const TextStyle(color: textWhite, fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 380,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: nameController,
                  style: const TextStyle(color: textWhite),
                  decoration: _fieldDecoration(hint: 'Book Name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Book name is required'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: authorController,
                  style: const TextStyle(color: textWhite),
                  decoration: _fieldDecoration(hint: 'Author'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: priceController,
                  keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: textWhite),
                  decoration: _fieldDecoration(hint: 'Price (₹)'),
                  validator: (value) {
                    final price = double.tryParse(value?.trim() ?? '');
                    if (price == null || price < 0) return 'Enter a valid price';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: qtyController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: textWhite),
                  decoration: _fieldDecoration(hint: 'Quantity'),
                  validator: (value) {
                    final qty = int.tryParse(value?.trim() ?? '');
                    if (qty == null || qty < 1) return 'Quantity must be at least 1';
                    if (qty > item.stock) {
                      return 'Available stock: ${item.stock}';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: cyan,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );

    if (result == true && mounted) {
      final newPrice = double.parse(priceController.text.trim());
      final newQty = int.parse(qtyController.text.trim());
      setState(() {
        billItems[index] = BillItem(
          bookName: nameController.text.trim(),
          author: authorController.text.trim(),
          price: newPrice,
          stock: item.stock,
          qty: newQty,
        );
      });
      _showMessage('Invoice item updated');
    }
    nameController.dispose();
    authorController.dispose();
    priceController.dispose();
    qtyController.dispose();
  }

  void removeItem(int index) {
    setState(() {
      billItems.removeAt(index);
    });
  }

// ============================================================
// QUANTITY
// ============================================================

  void increaseQty() {
    if (selectedBookId == null) {
      _showMessage('Please select a book first');
      return;
    }

    if (selectedQty < selectedStock) {
      setState(() {
        selectedQty++;
      });
    } else {
      _showMessage(
        'Maximum available stock is $selectedStock',
      );
    }
  }

  void decreaseQty() {
    if (selectedQty > 1) {
      setState(() {
        selectedQty--;
      });
    }
  }

// ============================================================
// PDF FONT LOADING
// English + Malayalam + Arabic
// ============================================================

  Future<Map<String, pw.Font>> _loadPdfFonts() async {
    final englishData = await rootBundle.load(
      'assets/fonts/NotoSans-VariableFont_wdth,wght.ttf',
    );

    final malayalamData = await rootBundle.load(
      'assets/fonts/NotoSansMalayalam-VariableFont_wdth,wght.ttf',
    );

    final arabicData = await rootBundle.load(
      'assets/fonts/NotoSansArabic-VariableFont_wdth,wght.ttf',
    );

    return {
      'english': pw.Font.ttf(englishData),
      'malayalam': pw.Font.ttf(malayalamData),
      'arabic': pw.Font.ttf(arabicData),
    };
  }

// ============================================================
// PRINT OPTIONS
// ============================================================

  Future<void> _showPrintOptions() async {
    if (billItems.isEmpty) {
      _showMessage(
        'Please add at least one book before printing',
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(
              color: borderColor,
            ),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.receipt_long_rounded,
                color: cyan,
              ),
              SizedBox(width: 10),
              Text(
                'Invoice Options',
                style: TextStyle(
                  color: textWhite,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(dialogContext);

                      Future.delayed(
                        const Duration(milliseconds: 200),
                        printBill,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cyan,
                      foregroundColor: const Color(0xFF00111C),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(
                      Icons.print_rounded,
                      size: 25,
                    ),
                    label: const Text(
                      'Print Bill',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(dialogContext);

                      Future.delayed(
                        const Duration(milliseconds: 200),
                        saveBillAsPdf,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: cyan,
                      side: const BorderSide(
                        color: cyan,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(
                      Icons.picture_as_pdf_rounded,
                      size: 25,
                    ),
                    label: const Text(
                      'Save as PDF',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      Future.delayed(const Duration(milliseconds: 200), shareBillPdf);
                    },
                    icon: const Icon(Icons.share_rounded),
                    label: const Text('Share PDF'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: textMuted,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

// ============================================================
// GENERATE MULTILINGUAL PDF
// ============================================================

  Future<Uint8List> _generateInvoicePdf() async {
    final fonts = await _loadPdfFonts();

// Optional branding images for the PDF. If an asset is missing, the
// invoice still generates normally without that image.
    pw.MemoryImage? logoImage;
    pw.MemoryImage? sealImage;
    try {
      final logoData = await rootBundle.load('assets/images/logo.png');
      logoImage = pw.MemoryImage(logoData.buffer.asUint8List());
    } catch (_) {
      logoImage = null;
    }
    try {
      final sealData = await rootBundle.load('assets/images/seal.png');
      sealImage = pw.MemoryImage(sealData.buffer.asUint8List());
    } catch (_) {
      sealImage = null;
    }

    final englishFont = fonts['english']!;
    final malayalamFont = fonts['malayalam']!;
    final arabicFont = fonts['arabic']!;

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: englishFont,
        bold: englishFont,
        italic: englishFont,
        boldItalic: englishFont,
        fontFallback: [
          malayalamFont,
          arabicFont,
        ],
      ),
    );

    final DateTime now = DateTime.now();

    final String customerName = customerController.text.trim().isEmpty
        ? 'Walk-in Customer'
        : customerController.text.trim();

    final String mobile = mobileController.text.trim();

    final String formattedDate = '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/'
        '${now.year}';

    final String formattedTime = '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';

    // Flutter's TextPainter shapes Malayalam correctly. Rasterize only cells
    // containing Malayalam; English and numeric cells remain selectable text.
    final bookNamePngs = await Future.wait(
      billItems.map((item) => _renderMalayalamTextForPdf(item.bookName)),
    );
    final authorPngs = await Future.wait(
      billItems.map((item) => _renderMalayalamTextForPdf(item.author)),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            pw.Center(
              child: pw.Column(
                children: [
                  if (logoImage != null) ...[
                    pw.Image(
                      logoImage,
                      width: 66,
                      height: 66,
                      fit: pw.BoxFit.contain,
                    ),
                    pw.SizedBox(height: 7),
                  ],
                  pw.Text(
                    'MARKAZ SANABILUL ULOOM',
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      fontSize: 22,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Text(
                    'BOOK SALES INVOICE',
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 18),
            pw.Divider(
              thickness: 1,
              color: PdfColors.grey600,
            ),
            pw.SizedBox(height: 12),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Bill To',
                        style: pw.TextStyle(
                          fontSize: 9,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text(
                        customerName,
                        style: pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                          fontFallback: [
                            malayalamFont,
                            arabicFont,
                          ],
                        ),
                      ),
                      if (mobile.isNotEmpty) ...[
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Mobile: $mobile',
                          style: const pw.TextStyle(
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Bill No: $billNumber',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      'Date: $formattedDate',
                      style: const pw.TextStyle(
                        fontSize: 10,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'Time: $formattedTime',
                      style: const pw.TextStyle(
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 22),
            pw.Table(
              border: pw.TableBorder.all(
                color: PdfColors.grey400,
                width: 0.5,
              ),
              columnWidths: {
                0: const pw.FixedColumnWidth(25),
                1: const pw.FlexColumnWidth(3),
                2: const pw.FlexColumnWidth(2),
                3: const pw.FlexColumnWidth(1.4),
                4: const pw.FixedColumnWidth(35),
                5: const pw.FlexColumnWidth(1.5),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFFE2F7FA),
                  ),
                  children: [
                    _pdfTableCell('#', header: true, malayalamFont: malayalamFont, arabicFont: arabicFont),
                    _pdfTableCell('Book Name', header: true, malayalamFont: malayalamFont, arabicFont: arabicFont),
                    _pdfTableCell('Author', header: true, malayalamFont: malayalamFont, arabicFont: arabicFont),
                    _pdfTableCell('Price', header: true, malayalamFont: malayalamFont, arabicFont: arabicFont),
                    _pdfTableCell('Qty', header: true, malayalamFont: malayalamFont, arabicFont: arabicFont),
                    _pdfTableCell('Total', header: true, malayalamFont: malayalamFont, arabicFont: arabicFont),
                  ],
                ),
                ...billItems.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  return pw.TableRow(
                    children: [
                      _pdfTableCell('${index + 1}', malayalamFont: malayalamFont, arabicFont: arabicFont),
                      _pdfTableCell(
                        item.bookName,
                        malayalamPng: bookNamePngs[index],
                        malayalamFont: malayalamFont,
                        arabicFont: arabicFont,
                      ),
                      _pdfTableCell(
                        item.author,
                        malayalamPng: authorPngs[index],
                        malayalamFont: malayalamFont,
                        arabicFont: arabicFont,
                      ),
                      _pdfTableCell('Rs. ${item.price.toStringAsFixed(2)}', malayalamFont: malayalamFont, arabicFont: arabicFont),
                      _pdfTableCell('${item.qty}', malayalamFont: malayalamFont, arabicFont: arabicFont),
                      _pdfTableCell('Rs. ${item.total.toStringAsFixed(2)}', malayalamFont: malayalamFont, arabicFont: arabicFont),
                    ],
                  );
                }),
              ],
            ),
            pw.SizedBox(height: 22),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Container(
                width: 260,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  border: pw.Border.all(
                    color: PdfColors.grey400,
                    width: 0.5,
                  ),
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(5),
                  ),
                ),
                child: pw.Column(
                  children: [
                    _pdfSummaryRow(
                      'Total Items',
                      '${billItems.length}',
                    ),
                    _pdfSummaryRow(
                      'Total Qty',
                      '$totalQty',
                    ),
                    _pdfSummaryRow(
                      'Sub Total',
                      'Rs. ${subTotal.toStringAsFixed(2)}',
                    ),
                    if (discountPercent > 0)
                      _pdfSummaryRow(
                        'Discount (${discountPercent.toStringAsFixed(1)}%)',
                        '- Rs. ${discountAmount.toStringAsFixed(2)}',
                      ),
                    if (gstPercent > 0)
                      _pdfSummaryRow(
                        'GST (${gstPercent.toStringAsFixed(1)}%)',
                        '+ Rs. ${gstAmount.toStringAsFixed(2)}',
                      ),
                    pw.SizedBox(height: 6),
                    pw.Divider(
                      thickness: 1.2,
                      color: PdfColors.grey700,
                    ),
                    pw.SizedBox(height: 6),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'GRAND TOTAL',
                          style: pw.TextStyle(
                            fontSize: 13,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'Rs. ${grandTotal.toStringAsFixed(2)}',
                          style: pw.TextStyle(
                            fontSize: 13,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (notesController.text.trim().isNotEmpty) ...[
              pw.SizedBox(height: 25),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  border: pw.Border.all(
                    color: PdfColors.grey300,
                  ),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Notes',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      notesController.text.trim(),
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontFallback: [
                          malayalamFont,
                          arabicFont,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            pw.SizedBox(height: 35),
            pw.Divider(
              color: PdfColors.grey400,
            ),
            pw.SizedBox(height: 8),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Authorized Signature',
                        style: const pw.TextStyle(
                          fontSize: 9,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 28),
                      pw.Container(
                        width: 150,
                        child: pw.Divider(
                          color: PdfColors.grey500,
                          thickness: 0.7,
                        ),
                      ),
                    ],
                  ),
                ),
                if (sealImage != null)
                  pw.Column(
                    children: [
                      pw.Image(
                        sealImage,
                        width: 88,
                        height: 88,
                        fit: pw.BoxFit.contain,
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'Official Seal',
                        style: const pw.TextStyle(
                          fontSize: 8,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Center(
              child: pw.Column(
                children: [
                  pw.Text(
                    'Thank you for your purchase!',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Text(
                    'MARKAZ SANABILUL ULOOM',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

// ============================================================
// PDF SUMMARY ROW
// ============================================================

  pw.Widget _pdfTableCell(
      String text, {
        bool header = false,
        Uint8List? malayalamPng,
        required pw.Font malayalamFont,
        required pw.Font arabicFont,
      }) {
    final pw.Widget content;
    if (malayalamPng != null) {
      content = pw.Image(
        pw.MemoryImage(malayalamPng),
        height: 12,
        fit: pw.BoxFit.contain,
        alignment: pw.Alignment.centerLeft,
      );
    } else {
      content = pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: header ? PdfColor.fromInt(0xFF10233F) : PdfColors.black,
          fontFallback: [malayalamFont, arabicFont],
        ),
      );
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(7),
      alignment: pw.Alignment.centerLeft,
      child: content,
    );
  }

  pw.Widget _pdfSummaryRow(
      String title,
      String value,
      ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(
        vertical: 4,
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            title,
            style: const pw.TextStyle(
              fontSize: 9,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

// Ask for one filename and reuse it for Save and Share.
  Future<String?> _askPdfFileName() async {
    pdfFileNameController.text = billNumber.trim().isEmpty
        ? 'Sanabil_Bill'
        : billNumber.trim();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('PDF File Name'),
        content: TextField(
          controller: pdfFileNameController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Enter file name',
            hintText: 'e.g. Sanabil Book Store December 2026',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, pdfFileNameController.text.trim()),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (name == null) return null;
    final cleaned = name
        .replaceAll(RegExp(r'[\\\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return cleaned.isEmpty ? (billNumber.isEmpty ? 'Sanabil_Bill' : billNumber) : cleaned;
  }

  Future<void> shareBillPdf() async {
    if (billItems.isEmpty) {
      _showMessage('Please add at least one book before sharing');
      return;
    }
    final fileName = await _askPdfFileName();
    if (fileName == null) return;
    setState(() => isPrinting = true);
    try {
      final bytes = await _generateInvoicePdf();
      await Printing.sharePdf(bytes: bytes, filename: '$fileName.pdf');
    } catch (e) {
      if (mounted) _showMessage('PDF share failed. Please try again.');
    } finally {
      if (mounted) setState(() => isPrinting = false);
    }
  }

// ============================================================
// PRINT BILL
// ============================================================

  Future<void> printBill() async {
    if (billItems.isEmpty) {
      _showMessage(
        'Please add at least one book before printing',
      );
      return;
    }

    final fileName = await _askPdfFileName();
    if (fileName == null) return;
    setState(() {
      isPrinting = true;
    });

    try {
      final Uint8List pdfBytes = await _generateInvoicePdf();

      await Printing.layoutPdf(
        name: fileName,
        onLayout: (PdfPageFormat format) async {
          return pdfBytes;
        },
      );
    } catch (e) {
      if (mounted) {
        _showMessage('Print error: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          isPrinting = false;
        });
      }
    }
  }

// ============================================================
// SAVE AS PDF
// ============================================================

  Future<void> saveBillAsPdf() async {
    if (billItems.isEmpty) {
      _showMessage(
        'Please add at least one book before saving PDF',
      );
      return;
    }

    final String? chosenName = await _askPdfFileName();
    if (chosenName == null) return;
    setState(() {
      isPrinting = true;
    });

    try {
      final Uint8List pdfBytes = await _generateInvoicePdf();

      final String cleanBillNumber = chosenName;

      final FileSaveLocation? saveLocation = await getSaveLocation(
        suggestedName: '$cleanBillNumber.pdf',
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'PDF Documents',
            extensions: ['pdf'],
          ),
        ],
      );

      if (saveLocation == null) {
        if (mounted) {
          _showMessage('PDF save cancelled');
        }
        return;
      }

      final XFile pdfFile = XFile.fromData(
        pdfBytes,
        mimeType: 'application/pdf',
        name: '$cleanBillNumber.pdf',
      );

      await pdfFile.saveTo(saveLocation.path);

      if (mounted) {
        _showMessage(
          'PDF saved successfully:\n${saveLocation.path}',
        );
      }
    } catch (e) {
      if (mounted) {
        _showMessage('PDF save error: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          isPrinting = false;
        });
      }
    }
  }

// ============================================================
// SAVE BILL TO FIREBASE
// ============================================================

  Future<void> saveBill() async {
    if (billItems.isEmpty) {
      _showMessage('Please add at least one book');
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final saleReference =
      FirebaseFirestore.instance.collection('sales').doc();
      await saleReference.set({
        'billNumber': billNumber,
        'orderId': _sourceOrderId,
        'customer': customerController.text.trim(),
        'customerName': customerController.text.trim(),
        'mobile': mobileController.text.trim(),
        'paymentMode': 'Cash',
        'pdfFileName': pdfFileNameController.text.trim(),
        'subTotal': subTotal,
        'discountPercent': discountPercent,
        'discountAmount': discountAmount,
        'gstPercent': gstPercent,
        'gstAmount': gstAmount,
        'grandTotal': grandTotal,
        'totalQty': totalQty,
        'notes': notesController.text.trim(),
        'date': Timestamp.now(),
        'createdAt': Timestamp.now(),
        'items': billItems.map((item) {
          return {
            'book': item.bookName,
            'author': item.author,
            'price': item.price,
            'stock': item.stock,
            'qty': item.qty,
            'total': item.total,
          };
        }).toList(),
      });

      if (_sourceOrderId != null && _sourceOrderId!.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('book_orders')
            .doc(_sourceOrderId)
            .set({
          'billGenerated': true,
          'billNumber': billNumber,
          'salesDocumentId': saleReference.id,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      if (!mounted) return;

      _showMessage('Bill Saved Successfully');

      clearBill(showMessage: false);
    } catch (e) {
      if (!mounted) return;

      _showMessage('Error saving bill: $e');
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

// ============================================================
// CLEAR BILL
// ============================================================

  void clearBill({bool showMessage = true}) {
    setState(() {
      customerController.clear();
      mobileController.clear();
      searchController.clear();
      discountController.text = '0';
      gstController.text = '0';
      notesController.clear();
      pdfFileNameController.clear();

      _resetSelectedBook();

      billItems.clear();
      _sourceOrderId = null;
      billNumber = '';
    });

    _generateBillNumber();

    if (showMessage) {
      _showMessage('Bill cleared');
    }
  }

// ============================================================
// MESSAGE
// ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF10233F),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 18),
        duration: const Duration(seconds: 3),
      ),
    );
  }

// ============================================================
// MAIN BUILD
// ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                constraints.maxWidth < 700 ? 12 : 18,
                constraints.maxWidth < 700 ? 12 : 18,
                constraints.maxWidth < 700 ? 12 : 18,
                96,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  // Keep the desktop invoice width, but let mobile use
                  // the actual viewport instead of forcing 1000px.
                  minWidth: constraints.maxWidth - 36,
                  minHeight: constraints.maxHeight,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 18),
                    _buildCustomerCard(),
                    const SizedBox(height: 16),
                    _buildAddItemsCard(),
                    const SizedBox(height: 16),
                    if (constraints.maxWidth < 700) ...[
                      _buildInvoiceItems(),
                      const SizedBox(height: 16),
                      _buildDiscountGstCard(),
                      const SizedBox(height: 16),
                      _buildNotesCard(),
                      const SizedBox(height: 16),
                      _buildInvoiceSummary(),
                    ] else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 7,
                            child: Column(
                              children: [
                                _buildInvoiceItems(),
                                const SizedBox(height: 16),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: _buildDiscountGstCard()),
                                    const SizedBox(width: 16),
                                    Expanded(child: _buildNotesCard()),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 3,
                            child: _buildInvoiceSummary(),
                          ),
                        ],
                      ),
                    const SizedBox(height: 18),
                    _buildBottomButtons(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

// ============================================================
// HEADER
// ============================================================

  Widget _buildHeader() {
    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 650;
      final infoBoxes = Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _headerInfoBox(
            icon: Icons.receipt_outlined,
            title: 'Bill No',
            value: billNumber,
            cyanValue: true,
            compact: compact,
          ),
          _headerInfoBox(
            icon: Icons.calendar_month_outlined,
            title: 'Date',
            value: DateTime.now().toString().substring(0, 10),
            compact: compact,
          ),
        ],
      );

      if (compact) {
        // On a narrow app window, place bill/date information below the title
        // instead of beside it, preventing the header's right-side overflow.
        return PremiumGlassCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF08AEBB), Color(0xFF35D5DF)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.receipt_long_rounded,
                        color: Color(0xFF10233F), size: 24),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Billing',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: textWhite,
                                fontSize: 23,
                                fontWeight: FontWeight.w900)),
                        SizedBox(height: 4),
                        Text('Create a new bill for your customer',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: textMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              infoBoxes,
            ],
          ),
        );
      }

      final info = Row(mainAxisSize: MainAxisSize.min, children: [
        _headerInfoBox(
          icon: Icons.receipt_outlined,
          title: 'Bill No',
          value: billNumber,
          cyanValue: true,
        ),
        const SizedBox(width: 8),
        _headerInfoBox(
          icon: Icons.calendar_month_outlined,
          title: 'Date',
          value: DateTime.now().toString().substring(0, 10),
        ),
      ]);
      return PremiumGlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        child: PremiumPageHeader(
          title: 'Billing',
          subtitle: 'Create a new bill for your customer',
          icon: Icons.receipt_long_rounded,
          trailing: info,
        ),
      );
    });
  }

  Widget _headerInfoBox({
    required IconData icon,
    required String title,
    required String value,
    bool cyanValue = false,
    bool compact = false,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 18,
        vertical: compact ? 8 : 12,
      ),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: borderColor,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: textMuted,
            size: 25,
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: textMuted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  color: cyanValue ? cyan : textWhite,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

// ============================================================
// CUSTOMER
// ============================================================

  Widget _buildCustomerCard() {
    return _premiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            Icons.person_outline_rounded,
            'Customer Details',
          ),
          const SizedBox(height: 18),
          LayoutBuilder(builder: (context, constraints) {
            final compact = constraints.maxWidth < 600;
            final nameField = _inputField(
                controller: customerController,
                hint: 'Customer Name',
                icon: Icons.person_outline);
            final phoneField = _inputField(
                controller: mobileController,
                hint: 'Mobile Number',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone);
            if (compact) {
              return Column(children: [
                nameField,
                const SizedBox(height: 12),
                phoneField
              ]);
            }
            return Row(children: [
              Expanded(child: nameField),
              const SizedBox(width: 16),
              Expanded(child: phoneField)
            ]);
          }),
        ],
      ),
    );
  }

// ============================================================
// ADD ITEMS
// ============================================================

  Widget _buildAddItemsCard() {
    return _premiumCard(
      borderHighlight: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              _sectionTitle(Icons.shopping_bag_outlined, 'Add Items'),
              const Text(
                'Search and add books to the invoice',
                style: TextStyle(color: textMuted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 18),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('books').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'Error loading books: ${snapshot.error}',
                  style: const TextStyle(color: Colors.redAccent),
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(color: cyan),
                  ),
                );
              }

              final allBooks = snapshot.data!.docs;
              final query = searchController.text.trim().toLowerCase();
              final filteredBooks = allBooks.where((doc) {
                final data = doc.data();
                final name = (data['name'] ?? '').toString().toLowerCase();
                final author = (data['author'] ?? '').toString().toLowerCase();
                final isbn = (data['isbn'] ?? '').toString().toLowerCase();
                return query.isEmpty ||
                    name.contains(query) ||
                    author.contains(query) ||
                    isbn.contains(query);
              }).toList();

              final selectedExists = selectedBookId != null &&
                  filteredBooks.any((doc) => doc.id == selectedBookId);

              Widget searchField() => RawAutocomplete<String>(
                textEditingController: searchController,
                focusNode: searchFocusNode,
                displayStringForOption: (documentId) {
                  final doc = allBooks.where((book) => book.id == documentId);
                  return doc.isEmpty
                      ? searchController.text
                      : (doc.first.data()['name'] ?? '').toString();
                },
                optionsBuilder: (textEditingValue) {
                  final typed = textEditingValue.text.trim().toLowerCase();
                  if (typed.isEmpty) return const Iterable<String>.empty();
                  return allBooks.where((doc) {
                    final data = doc.data();
                    final name = (data['name'] ?? '').toString().toLowerCase();
                    final author = (data['author'] ?? '').toString().toLowerCase();
                    final isbn = (data['isbn'] ?? '').toString().toLowerCase();
                    return name.contains(typed) ||
                        author.contains(typed) ||
                        isbn.contains(typed);
                  }).map((doc) => doc.id);
                },
                onSelected: (documentId) {
                  final matches = allBooks.where((book) => book.id == documentId);
                  if (matches.isEmpty) return;
                  final data = matches.first.data();
                  final bookName = (data['name'] ?? '').toString();
                  searchController.text = bookName;
                  setState(() {
                    selectedBookId = documentId;
                    selectedBookName = bookName;
                    selectedAuthor = (data['author'] ?? '').toString();
                    selectedPrice = (data['price'] as num?)?.toDouble() ?? 0;
                    selectedStock = (data['stock'] as num?)?.toInt() ?? 0;
                    selectedQty = 1;
                  });
                },
                fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                  return TextField(
                    controller: controller,
                    focusNode: focusNode,
                    onSubmitted: (_) => onFieldSubmitted(),
                    style: const TextStyle(color: textWhite),
                    decoration: _fieldDecoration(
                      hint: 'Search by book name, author or ISBN...',
                      icon: Icons.search,
                    ),
                  );
                },
                optionsViewBuilder: (context, onSelected, options) {
                  final ids = options.toList();
                  if (ids.isEmpty) return const SizedBox.shrink();
                  return Align(
                    alignment: Alignment.topLeft,
                    child: Material(
                      elevation: 8,
                      color: cardColor,
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 420,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 280),
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            shrinkWrap: true,
                            itemCount: ids.length,
                            separatorBuilder: (_, __) =>
                                Divider(height: 1, color: borderColor),
                            itemBuilder: (context, index) {
                              final doc = allBooks.firstWhere(
                                    (book) => book.id == ids[index],
                              );
                              final data = doc.data();
                              final name = (data['name'] ?? 'Unnamed Book').toString();
                              final author = (data['author'] ?? '').toString();
                              final price = (data['price'] as num?)?.toDouble() ?? 0;
                              return ListTile(
                                dense: true,
                                title: Text(name,
                                    style: const TextStyle(
                                        color: textWhite,
                                        fontWeight: FontWeight.w600)),
                                subtitle: Text(
                                  '${author.isEmpty ? '' : '$author • '}${'₹${price.toStringAsFixed(2)}'}',
                                  style: const TextStyle(color: textMuted),
                                ),
                                onTap: () => onSelected(ids[index]),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );

              Widget bookDropdown() => DropdownButtonFormField<String>(
                initialValue: selectedExists ? selectedBookId : null,
                isExpanded: true,
                dropdownColor: cardColor,
                icon:
                const Icon(Icons.keyboard_arrow_down, color: textMuted),
                style: const TextStyle(color: textWhite),
                decoration: _fieldDecoration(hint: 'Select Book'),
                items: filteredBooks.map((doc) {
                  final name =
                  (doc.data()['name'] ?? 'Unnamed Book').toString();
                  return DropdownMenuItem<String>(
                    value: doc.id,
                    child: Text(name, overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: (documentId) {
                  if (documentId == null) return;
                  final doc = filteredBooks
                      .firstWhere((book) => book.id == documentId);
                  final data = doc.data();
                  setState(() {
                    selectedBookId = documentId;
                    selectedBookName = (data['name'] ?? '').toString();
                    selectedAuthor = (data['author'] ?? '').toString();
                    selectedPrice =
                        (data['price'] as num?)?.toDouble() ?? 0;
                    selectedStock = (data['stock'] as num?)?.toInt() ?? 0;
                    selectedQty = 1;
                  });
                },
              );

              Widget quantityControl({bool fullWidth = false}) => Container(
                width: fullWidth ? double.infinity : 170,
                height: 56,
                decoration: BoxDecoration(
                  color: fieldColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    IconButton(
                      onPressed: decreaseQty,
                      icon: const Icon(Icons.remove, color: textMuted),
                    ),
                    Text(
                      '$selectedQty',
                      style: const TextStyle(
                        color: textWhite,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: increaseQty,
                      icon: const Icon(Icons.add, color: textWhite),
                    ),
                  ],
                ),
              );

              Widget priceBox() => Container(
                height: 56,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: fieldColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  '₹${selectedPrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: textWhite,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );

              Widget addButton() => SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: addItem,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cyan,
                    foregroundColor: const Color(0xFF00111C),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text(
                    'Add Item',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              );

              return LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 700) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        searchField(),
                        const SizedBox(height: 12),
                        bookDropdown(),
                        const SizedBox(height: 12),
                        quantityControl(fullWidth: true),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(child: priceBox()),
                            const SizedBox(width: 10),
                            Expanded(child: addButton()),
                          ],
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(flex: 4, child: searchField()),
                      const SizedBox(width: 14),
                      Expanded(flex: 3, child: bookDropdown()),
                      const SizedBox(width: 14),
                      SizedBox(width: 150, child: quantityControl()),
                      const SizedBox(width: 14),
                      SizedBox(width: 130, child: priceBox()),
                      const SizedBox(width: 14),
                      SizedBox(width: 135, child: addButton()),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceItems() {
    return _premiumCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 700;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(Icons.receipt_long_outlined, 'Invoice Items'),
              const SizedBox(height: 18),
              if (compact)
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: fieldColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor),
                  ),
                  child: billItems.isEmpty
                      ? const Padding(
                    padding: EdgeInsets.symmetric(
                        vertical: 34, horizontal: 12),
                    child: Column(
                      children: [
                        Icon(Icons.description_outlined,
                            size: 42, color: textMuted),
                        SizedBox(height: 10),
                        Text(
                          'No items added yet',
                          style: TextStyle(
                            color: textWhite,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Select a book and click Add Item.',
                          textAlign: TextAlign.center,
                          style:
                          TextStyle(color: textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  )
                      : Column(
                    children: billItems.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: borderColor.withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: cyan.withValues(alpha: 0.12),
                                    borderRadius:
                                    BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${index + 1}',
                                    style: const TextStyle(
                                      color: cyan,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.bookName,
                                        style: const TextStyle(
                                          color: textWhite,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (item.author
                                          .trim()
                                          .isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          item.author,
                                          style: const TextStyle(
                                            color: textMuted,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit item',
                                  onPressed: () => editInvoiceItem(index),
                                  icon: const Icon(Icons.edit_outlined, color: cyan),
                                ),
                                IconButton(
                                  tooltip: 'Remove item',
                                  onPressed: () => removeItem(index),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.redAccent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 16,
                              runSpacing: 8,
                              children: [
                                _mobileItemDetail('Price',
                                    '₹${item.price.toStringAsFixed(2)}'),
                                _mobileItemDetail('Qty', '${item.qty}'),
                                _mobileItemDetail('Total',
                                    '₹${item.total.toStringAsFixed(2)}',
                                    highlight: true),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  height: 330,
                  decoration: BoxDecoration(
                    color: fieldColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    children: [
                      Container(
                        height: 50,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: const BoxDecoration(
                          color: Color(0xFFE2F7FA),
                          borderRadius:
                          BorderRadius.vertical(top: Radius.circular(10)),
                        ),
                        child: const Row(
                          children: [
                            SizedBox(
                                width: 36,
                                child: Text('#',
                                    style: TextStyle(
                                        color: Color(0xFF10233F),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800))),
                            Expanded(
                                flex: 3,
                                child: Text('Book Name',
                                    style: TextStyle(
                                        color: Color(0xFF10233F),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800))),
                            Expanded(
                                flex: 2,
                                child: Text('Author',
                                    style: TextStyle(
                                        color: Color(0xFF10233F),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800))),
                            Expanded(
                                child: Text('Price',
                                    style: TextStyle(
                                        color: Color(0xFF10233F),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800))),
                            Expanded(
                                child: Text('Qty',
                                    style: TextStyle(
                                        color: Color(0xFF10233F),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800))),
                            Expanded(
                                child: Text('Total',
                                    style: TextStyle(
                                        color: Color(0xFF10233F),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800))),
                            SizedBox(
                                width: 90,
                                child: Text('Action',
                                    style: TextStyle(
                                        color: Color(0xFF10233F),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800))),
                          ],
                        ),
                      ),
                      Expanded(
                        child: billItems.isEmpty
                            ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.description_outlined,
                                  size: 48, color: textMuted),
                              SizedBox(height: 10),
                              Text(
                                'No items added yet',
                                style: TextStyle(
                                    color: textWhite,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold),
                              ),
                              SizedBox(height: 5),
                              Text(
                                'Select a book and click Add Item.',
                                style: TextStyle(
                                    color: textMuted, fontSize: 12),
                              ),
                            ],
                          ),
                        )
                            : Scrollbar(
                          controller: _invoiceItemsScrollController,
                          thumbVisibility: true,
                          child: ListView.builder(
                            controller: _invoiceItemsScrollController,
                            itemCount: billItems.length,
                            itemBuilder: (context, index) {
                              final item = billItems[index];
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(
                                  border: Border(
                                      bottom:
                                      BorderSide(color: borderColor)),
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(
                                        width: 36,
                                        child: Text('${index + 1}',
                                            style: const TextStyle(
                                                color: textMuted))),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        item.bookName,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: textWhite,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        item.author,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: textMuted),
                                      ),
                                    ),
                                    Expanded(
                                        child: Text(
                                            '₹${item.price.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                                color: textWhite))),
                                    Expanded(
                                        child: Text('${item.qty}',
                                            style: const TextStyle(
                                                color: textWhite))),
                                    Expanded(
                                        child: Text(
                                            '₹${item.total.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                                color: cyan,
                                                fontWeight:
                                                FontWeight.bold))),
                                    SizedBox(
                                      width: 90,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          IconButton(
                                            tooltip: 'Edit item',
                                            onPressed: () => editInvoiceItem(index),
                                            icon: const Icon(Icons.edit_outlined,
                                                color: cyan, size: 20),
                                          ),
                                          IconButton(
                                            tooltip: 'Remove item',
                                            onPressed: () => removeItem(index),
                                            icon: const Icon(
                                                Icons.delete_outline,
                                                color: Colors.redAccent,
                                                size: 20),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _mobileItemDetail(String title, String value,
      {bool highlight = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: textMuted, fontSize: 11)),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: highlight ? cyan : textWhite,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildDiscountGstCard() {
    return _premiumCard(
      child: LayoutBuilder(builder: (context, constraints) {
        final compact = constraints.maxWidth < 480;
        final discount = _percentageField(
            controller: discountController,
            icon: Icons.sell_outlined,
            title: 'Discount (%)');
        final gst = _percentageField(
            controller: gstController, icon: Icons.language, title: 'GST (%)');
        if (compact)
          return Column(children: [discount, const SizedBox(height: 16), gst]);
        return Row(children: [
          Expanded(child: discount),
          const SizedBox(width: 24),
          Expanded(child: gst)
        ]);
      }),
    );
  }

  Widget _percentageField({
    required TextEditingController controller,
    required IconData icon,
    required String title,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: cyan,
          size: 22,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: textWhite,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(
                  color: textWhite,
                ),
                decoration: InputDecoration(
                  suffixText: '%',
                  suffixStyle: const TextStyle(
                    color: textMuted,
                  ),
                  filled: true,
                  fillColor: fieldColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

// ============================================================
// NOTES
// ============================================================

  Widget _buildNotesCard() {
    return _premiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Notes (Optional)',
            style: TextStyle(
              color: textWhite,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: notesController,
            maxLines: 3,
            style: const TextStyle(
              color: textWhite,
            ),
            decoration: _fieldDecoration(
              hint: 'Add any additional notes...',
            ),
          ),
        ],
      ),
    );
  }

// ============================================================
// SUMMARY
// ============================================================

  Widget _buildInvoiceSummary() {
    return _premiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            Icons.assignment_outlined,
            'Invoice Summary',
          ),
          const SizedBox(height: 30),
          _summaryRow(
            'Total Items',
            '${billItems.length}',
          ),
          _summaryDivider(),
          _summaryRow(
            'Total Qty',
            '$totalQty',
          ),
          _summaryDivider(),
          _summaryRow(
            'Sub Total',
            '₹${subTotal.toStringAsFixed(2)}',
          ),
          _summaryDivider(),
          _summaryRow(
            'Discount',
            '- ₹${discountAmount.toStringAsFixed(2)}',
          ),
          _summaryDivider(),
          _summaryRow(
            'GST',
            '+ ₹${gstAmount.toStringAsFixed(2)}',
          ),
          const SizedBox(height: 14),
          const Divider(
            color: Color(0xFF496078),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Grand Total',
                style: TextStyle(
                  color: textWhite,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '₹${grandTotal.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: cyan,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  Widget _summaryRow(
      String title,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 10,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: textMuted,
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: textWhite,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryDivider() {
    return const Divider(
      color: Color(0xFF173554),
      height: 1,
    );
  }

// ============================================================
// BOTTOM BUTTONS
// ============================================================

  Widget _buildBottomButtons() {
    final compact = MediaQuery.sizeOf(context).width < 600;
    final printButton = SizedBox(
        width: double.infinity,
        height: 58,
        child: OutlinedButton.icon(
          onPressed: isPrinting ? null : _showPrintOptions,
          style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF087F8C),
              backgroundColor: const Color(0xFFE8F8FA),
              side: const BorderSide(color: Color(0xFF8ADDE3)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
          icon: isPrinting
              ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.print),
          label: Text(isPrinting ? 'Processing...' : 'Print / PDF',
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ));
    final saveButton = SizedBox(
        width: double.infinity,
        height: 58,
        child: ElevatedButton.icon(
          onPressed: isSaving ? null : saveBill,
          style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF08AEBB),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
          icon: isSaving
              ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.black))
              : const Icon(Icons.save),
          label: Text(isSaving ? 'Saving...' : 'Save Bill',
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ));
    final clearButton = SizedBox(
        width: double.infinity,
        height: 58,
        child: OutlinedButton.icon(
          onPressed: () => clearBill(),
          style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFB42335),
              backgroundColor: const Color(0xFFFFF3F4),
              side: const BorderSide(color: Color(0xFFF2B8C0)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Clear Bill',
              style: TextStyle(fontWeight: FontWeight.bold)),
        ));
    if (compact)
      return Column(children: [
        printButton,
        const SizedBox(height: 12),
        saveButton,
        const SizedBox(height: 12),
        clearButton
      ]);
    return Row(children: [
      Expanded(child: printButton),
      const SizedBox(width: 24),
      Expanded(child: saveButton),
      const SizedBox(width: 24),
      Expanded(child: clearButton)
    ]);
  }

  Widget _premiumCard({
    required Widget child,
    bool borderHighlight = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: borderHighlight ? cyan.withValues(alpha: 0.45) : borderColor,
        ),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(
      IconData icon,
      String title,
      ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          color: cyan,
          size: 22,
        ),
        const SizedBox(width: 9),
        Text(
          title,
          style: const TextStyle(
            color: cyan,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(
        color: textWhite,
      ),
      decoration: _fieldDecoration(
        hint: hint,
        icon: icon,
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String hint,
    IconData? icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: textMuted,
      ),
      prefixIcon: icon == null
          ? null
          : Icon(
        icon,
        color: textMuted,
      ),
      filled: true,
      fillColor: fieldColor,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: borderColor,
        ),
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
          width: 1.4,
        ),
      ),
    );
  }

  Widget _squareButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: fieldColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: borderColor,
          ),
        ),
        child: Icon(
          icon,
          color: textMuted,
        ),
      ),
    );
  }
}
