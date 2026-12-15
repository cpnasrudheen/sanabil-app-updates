import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_selector/file_selector.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../widgets/premium_ui.dart';

/// Accounts module: income & expense ledger for
/// Sanabil Book and the School.
/// Firestore collection: `account_entries`
/// Fields: type, unit, category, amount, mode, party, ref, voucher, note,
///         date, createdAt, recordedAt
class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _Entry {
  final String id, type, unit, category, mode, party, ref, voucher, note;
  final double amount;
  final DateTime date, recorded;
  const _Entry({
    required this.id,
    required this.type,
    required this.unit,
    required this.category,
    required this.mode,
    required this.party,
    required this.ref,
    required this.voucher,
    required this.note,
    required this.amount,
    required this.date,
    required this.recorded,
  });
  bool get isIncome => type == 'income';
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  // ---------- constants ----------
  static const Color _white = Color(0xFF10233F);
  static const Color _muted = Color(0xFF607589);
  static const Color _red = Color(0xFFFF7388);
  static const Color _green = Color(0xFF3DDC97);
  static const Color _field = Color(0xFFF5FAFC);
  static const Color _line = Color(0x1A10233F);

  static const Map<String, String> _unitNames = {
    'all': 'All Units',
    'sanabil': 'Sanabil Book',
    'school': 'School',
  };
  static const List<String> _modes = [
    'Cash',
    'Bank Transfer',
    'UPI',
    'Cheque',
    'Card'
  ];
  static const List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December'
  ];

  static const Map<String, Map<String, List<String>>> _cats = {
    'sanabil': {
      'expense': [
        'Staff Salary',
        'Electricity',
        'Transport Charge',
        'Courier Charge',
        'Packing',
        'Stationery',
        'Stationery',
        'Advertisement',
        'Other Expense',
      ],
      'income': ['Other Sales', 'Commission', 'Donation', 'Other Income'],
    },
    'school': {
      'expense': [
        'Teachers Salary',
        'Staff Salary',
        'Electricity',
        'Food',
        'Books',
        'Maintenance & Repair',
        'Transport',
        'Events & Programs',
        'Administration',
        'Other Expense',
      ],
      'income': [
        'Student Fees',
        'Donations',
        'Zakat & Sadaqah',
        'Other Income',
      ],
    },
  };

  // ---------- state ----------
  final _col = FirebaseFirestore.instance.collection('account_entries');
  // BillingScreen.saveBill() writes completed bills to `sales`.
  // Read the same collection so Accounts reflects saved bill revenue.
  final _sales = FirebaseFirestore.instance.collection('sales');
  final _scroll = ScrollController();

  final _amountCtrl = TextEditingController();
  final _partyCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();

  // view filters
  String _unitFilter = 'all';
  String _period = 'Month';
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDay = DateTime.now();
  int _year = DateTime.now().year;

  // Category Summary has its own independent period selectors.
  String _chartPeriod = 'Month';
  DateTime _chartMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _chartDay = DateTime.now();
  int _chartYear = DateTime.now().year;
  String _typeFilter = 'all';
  String _catFilter = 'All';
  String _query = '';

  // form
  String _type = 'expense';
  String _unit = 'sanabil';
  String _category = _cats['sanabil']!['expense']!.first;
  String _mode = 'Cash';
  DateTime _date = DateTime.now();
  String? _editingId;
  bool _saving = false;

  @override
  void dispose() {
    _scroll.dispose();
    _amountCtrl.dispose();
    _partyCtrl.dispose();
    _refCtrl.dispose();
    _noteCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ---------- helpers ----------
  List<String> _catsFor(String unit, String type) {
    if (unit != 'all') return _cats[unit]![type]!;
    final combined = <String>{};
    for (final unitCategories in _cats.values) {
      combined.addAll(unitCategories[type] ?? const <String>[]);
    }
    return combined.toList()..sort();
  }

  List<String> get _allCats {
    final s = <String>{};
    for (final u in _cats.values) {
      for (final l in u.values) {
        s.addAll(l);
      }
    }
    return s.toList()..sort();
  }

  String _money(double v) {
    final neg = v < 0;
    final parts = v.abs().toStringAsFixed(2).split('.');
    var i = parts[0];
    if (i.length > 3) {
      final last3 = i.substring(i.length - 3);
      var rest = i.substring(0, i.length - 3);
      final groups = <String>[];
      while (rest.length > 2) {
        groups.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) groups.insert(0, rest);
      i = '${groups.join(',')},$last3';
    }
    return '${neg ? '-' : ''}₹$i.${parts[1]}';
  }

  String _day(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  DateTime? _dt(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v);
    return null;
  }

  double _num(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) {
      return double.tryParse(
          v.replaceAll(',', '').replaceAll('₹', '').trim()) ??
          0;
    }
    return 0;
  }

  _Entry? _parse(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final date = _dt(d['date']) ?? _dt(d['createdAt']);
    if (date == null) return null;
    return _Entry(
      id: doc.id,
      type: (d['type'] ?? 'expense').toString(),
      unit: (d['unit'] ?? 'sanabil').toString(),
      category: (d['category'] ?? 'Other').toString(),
      mode: (d['mode'] ?? 'Cash').toString(),
      party: (d['party'] ?? '').toString(),
      ref: (d['ref'] ?? '').toString(),
      voucher: (d['voucher'] ?? '').toString(),
      note: (d['note'] ?? '').toString(),
      amount: _num(d['amount']),
      date: date,
      recorded: _dt(d['recordedAt']) ?? date,
    );
  }

  bool _inPeriod(DateTime d) {
    if (_period == 'All') return true;
    if (_period == 'Year') return d.year == _year;
    if (_period == 'Day') {
      return d.year == _selectedDay.year &&
          d.month == _selectedDay.month && d.day == _selectedDay.day;
    }
    return d.year == _month.year && d.month == _month.month;
  }

  bool _inChartPeriod(DateTime d) {
    if (_chartPeriod == 'All') return true;
    if (_chartPeriod == 'Year') return d.year == _chartYear;
    if (_chartPeriod == 'Day') {
      return d.year == _chartDay.year &&
          d.month == _chartDay.month && d.day == _chartDay.day;
    }
    return d.year == _chartMonth.year && d.month == _chartMonth.month;
  }

  String get _chartPeriodLabel {
    if (_chartPeriod == 'All') return 'All time';
    if (_chartPeriod == 'Year') return '$_chartYear';
    if (_chartPeriod == 'Day') return _day(_chartDay);
    return '${_months[_chartMonth.month - 1]} ${_chartMonth.year}';
  }

  String get _periodLabel {
    if (_period == 'All') return 'All time';
    if (_period == 'Year') return '$_year';
    if (_period == 'Day') return _day(_selectedDay);
    return '${_months[_month.month - 1]} ${_month.year}';
  }

  double _autoSales(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      {bool chart = false}
      ) {
    double t = 0;
    for (final doc in docs) {
      final d = doc.data();
      final st = (d['status'] ?? '').toString().toLowerCase();
      if (st == 'cancelled' || st == 'canceled' || st == 'refunded') continue;
      DateTime? dt;
      for (final k in ['createdAt', 'date', 'billDate', 'updatedAt']) {
        dt = _dt(d[k]);
        if (dt != null) break;
      }
      if (dt == null || !(chart ? _inChartPeriod(dt) : _inPeriod(dt))) continue;
      for (final k in ['grandTotal', 'totalAmount', 'total', 'amount']) {
        final a = _num(d[k]);
        if (a != 0) {
          t += a;
          break;
        }
      }
    }
    return t;
  }

  double _autoBookOrderIncome(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      {bool chart = false}) {
    double total = 0;
    for (final doc in docs) {
      final d = doc.data();
      final paymentStatus = (d['paymentStatus'] ?? '').toString().toLowerCase();
      // Only money actually received and verified is counted as income.
      if (paymentStatus != 'verified' && paymentStatus != 'paid') continue;
      final status = (d['status'] ?? '').toString().toLowerCase();
      if (status == 'cancelled' || status == 'canceled' || status == 'refunded') continue;
      DateTime? date;
      for (final key in ['paymentVerifiedAt', 'paidAt', 'paymentDate', 'updatedAt', 'createdAt', 'date']) {
        date = _dt(d[key]);
        if (date != null) break;
      }
      if (date == null || !(chart ? _inChartPeriod(date) : _inPeriod(date))) continue;
      final amount = _num(d['paidAmount']) > 0
          ? _num(d['paidAmount'])
          : (_num(d['totalAmount']) > 0
          ? _num(d['totalAmount'])
          : (_num(d['amount']) > 0 ? _num(d['amount']) : _num(d['grandTotal'])));
      if (amount > 0) total += amount;
    }
    return total;
  }

  void _snack(String m) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  // ---------- actions ----------
  void _resetForm() {
    _editingId = null;
    _amountCtrl.clear();
    _partyCtrl.clear();
    _refCtrl.clear();
    _noteCtrl.clear();
    _date = DateTime.now();
    _mode = 'Cash';
    _category = _catsFor(_unit, _type).first;
  }

  Future<void> _pickDate() async {
    final p = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (p != null) setState(() => _date = p);
  }

  String _newVoucher() {
    final now = DateTime.now();
    final prefix = _unit == 'school' ? 'SCH' : (_unit == 'all' ? 'ALL' : 'SAN');
    final kind = _type == 'income' ? 'R' : 'P';
    final ymd =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final tail =
    (now.millisecondsSinceEpoch % 10000).toString().padLeft(4, '0');
    return '$prefix-$kind-$ymd-$tail';
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '').trim());
    if (amount == null || amount <= 0) {
      _snack('Please enter a valid amount');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final ts = Timestamp.fromDate(_date);
      final data = <String, dynamic>{
        'type': _type,
        'unit': _unit,
        'category': _category,
        'amount': amount,
        'mode': _mode,
        'party': _partyCtrl.text.trim(),
        'ref': _refCtrl.text.trim(),
        'note': _noteCtrl.text.trim(),
        'date': ts,
        'createdAt': ts,
      };
      if (_editingId == null) {
        data['voucher'] = _newVoucher();
        data['recordedAt'] = Timestamp.now();
        await _col.add(data);
        _snack('Entry saved');
      } else if (_editingId!.startsWith('sales:')) {
        final saleId = _editingId!.substring('sales:'.length);
        await _sales.doc(saleId).update({
          'customer': _partyCtrl.text.trim(),
          'customerName': _partyCtrl.text.trim(),
          'grandTotal': amount,
          'totalAmount': amount,
          'paymentMode': _mode,
          'mode': _mode,
          'date': ts,
          'billDate': ts,
          'notes': _noteCtrl.text.trim(),
          'accountCategory': _category,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        _snack('Bill account details updated');
      } else {
        await _col.doc(_editingId).update(data);
        _snack('Entry updated');
      }
      if (mounted) {
        setState(() {
          if (_unitFilter != 'all' && _unitFilter != _unit) _unitFilter = _unit;
          if (_period == 'Month') _month = DateTime(_date.year, _date.month);
          if (_period == 'Year') _year = _date.year;
          _typeFilter = 'all';
          _catFilter = 'All';
          _query = '';
          _searchCtrl.clear();
          _resetForm();
        });
      }
    } catch (e) {
      if (mounted) {
        showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            backgroundColor: Colors.white,
            title: const Text('Entry was not saved',
                style: TextStyle(color: _white)),
            content: Text(
              '$e\n\nIf this says "permission-denied", allow read and write for the '
                  '"account_entries" collection in Firebase Console > Firestore > Rules.',
              style: const TextStyle(color: _muted),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(c), child: const Text('OK'))
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _resetFilters() {
    setState(() {
      _unitFilter = 'all';
      _period = 'All';
      _typeFilter = 'all';
      _catFilter = 'All';
      _query = '';
      _searchCtrl.clear();
    });
  }

  void _startEdit(_Entry e) {
    setState(() {
      _editingId = e.id;
      _type = e.type;
      _unit = _cats.containsKey(e.unit) ? e.unit : 'sanabil';
      final list = _catsFor(_unit, _type);
      _category = list.contains(e.category) ? e.category : list.first;
      _mode = _modes.contains(e.mode) ? e.mode : 'Cash';
      _amountCtrl.text = e.amount.toStringAsFixed(2);
      _partyCtrl.text = e.party;
      _refCtrl.text = e.ref;
      _noteCtrl.text = e.note;
      _date = e.date;
    });
    if (_scroll.hasClients) {
      _scroll.animateTo(0,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  // Full invoice editor for a Billing sale. Updates only the selected sales
  // document; it never creates a second sale or changes other transactions.
  Future<void> _editSalesBill(String saleId) async {
    final ref = _sales.doc(saleId);
    final snap = await ref.get();
    if (!snap.exists || !mounted) {
      _snack('Bill not found');
      return;
    }
    final data = snap.data() ?? <String, dynamic>{};
    final customer = TextEditingController(text: (data['customerName'] ?? data['customer'] ?? '').toString());
    final mobile = TextEditingController(text: (data['mobile'] ?? '').toString());
    final notes = TextEditingController(text: (data['notes'] ?? '').toString());
    final fileName = TextEditingController(text: (data['pdfFileName'] ?? data['billNumber'] ?? 'Sanabil_Bill').toString());
    final discount = TextEditingController(text: _num(data['discountPercent']).toString());
    final gst = TextEditingController(text: _num(data['gstPercent']).toString());
    String paymentMode = (data['paymentMode'] ?? data['mode'] ?? 'Cash').toString();
    DateTime billDate = _dt(data['date']) ?? DateTime.now();
    final items = ((data['items'] as List?) ?? []).map((x) {
      final m = Map<String, dynamic>.from(x as Map);
      return <String, dynamic>{
        'book': (m['book'] ?? m['bookName'] ?? '').toString(),
        'author': (m['author'] ?? '').toString(),
        'price': _num(m['price']),
        'qty': (_num(m['qty']).toInt()).clamp(1, 999999),
        'stock': _num(m['stock']).toInt(),
      };
    }).toList();
    double sub() => items.fold(0.0, (v, x) => v + _num(x['price']) * _num(x['qty']));
    double total() {
      final d = (double.tryParse(discount.text) ?? 0).clamp(0, 100);
      final g = (double.tryParse(gst.text) ?? 0).clamp(0, 100);
      final after = sub() * (1 - d / 100);
      return after * (1 + g / 100);
    }
    Future<Uint8List> makePdf() async {
      final doc = pw.Document();
      doc.addPage(pw.MultiPage(pageFormat: PdfPageFormat.a4, build: (_) => [
        pw.Text('MARKAZ SANABILUL ULOOM', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Text('Invoice: ${(data['billNumber'] ?? saleId).toString()}'),
        pw.Text('Date: ${_day(billDate)}'),
        pw.Text('Customer: ${customer.text}'),
        pw.Text('Mobile: ${mobile.text}'),
        pw.SizedBox(height: 16),
        pw.Table.fromTextArray(
          headers: ['#', 'Book', 'Author', 'Price', 'Qty', 'Total'],
          data: items.asMap().entries.map((e) => [
            '${e.key + 1}', e.value['book'].toString(), e.value['author'].toString(),
            _money(_num(e.value['price'])), '${e.value['qty']}',
            _money(_num(e.value['price']) * _num(e.value['qty']))
          ]).toList(),
        ),
        pw.SizedBox(height: 12),
        pw.Align(alignment: pw.Alignment.centerRight, child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Text('Subtotal: ${_money(sub())}'),
          pw.Text('Discount: ${discount.text}%'),
          pw.Text('GST: ${gst.text}%'),
          pw.Text('Grand Total: ${_money(total())}', style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
        ])),
        if (notes.text.trim().isNotEmpty) pw.Text('Notes: ${notes.text}'),
      ]));
      return doc.save();
    }
    await showDialog<void>(context: context, barrierDismissible: false, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlg) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Edit Complete Bill'),
        content: SizedBox(width: 760, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: customer, decoration: const InputDecoration(labelText: 'Customer Name')),
          TextField(controller: mobile, decoration: const InputDecoration(labelText: 'Mobile Number')),
          const SizedBox(height: 8),
          Row(children: [Expanded(child: DropdownButtonFormField<String>(value: _modes.contains(paymentMode) ? paymentMode : 'Cash', decoration: const InputDecoration(labelText: 'Payment Mode'), items: _modes.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(), onChanged: (v) => setDlg(() => paymentMode = v ?? 'Cash'))), const SizedBox(width: 8), TextButton(onPressed: () async { final d = await showDatePicker(context: ctx, initialDate: billDate, firstDate: DateTime(2015), lastDate: DateTime.now().add(const Duration(days: 365))); if (d != null) setDlg(() => billDate = d); }, child: Text(_day(billDate)))]),
          const Divider(height: 24),
          ...items.asMap().entries.map((entry) {
            final i = entry.key; final item = entry.value;
            final name = TextEditingController(text: item['book'].toString());
            final author = TextEditingController(text: item['author'].toString());
            final price = TextEditingController(text: _num(item['price']).toStringAsFixed(2));
            final qty = TextEditingController(text: item['qty'].toString());
            return Card(margin: const EdgeInsets.only(bottom: 8), child: Padding(padding: const EdgeInsets.all(8), child: Column(children: [
              Row(children: [Expanded(child: Text('Item ${i+1}', style: const TextStyle(fontWeight: FontWeight.bold))), IconButton(onPressed: () => setDlg(() => items.removeAt(i)), icon: const Icon(Icons.delete_outline, color: Colors.red))]),
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Book Name'), onChanged: (v) => item['book'] = v),
              TextField(controller: author, decoration: const InputDecoration(labelText: 'Author'), onChanged: (v) => item['author'] = v),
              Row(children: [Expanded(child: TextField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Unit Price'), onChanged: (v) => item['price'] = double.tryParse(v) ?? 0)), const SizedBox(width: 8), Expanded(child: TextField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Quantity'), onChanged: (v) => item['qty'] = int.tryParse(v) ?? 1))]),
              Align(alignment: Alignment.centerRight, child: Text('Line Total: ${_money(_num(item['price']) * _num(item['qty']))}')),
            ])));
          }),
          Align(alignment: Alignment.centerLeft, child: OutlinedButton.icon(onPressed: () => setDlg(() => items.add({'book':'','author':'','price':0.0,'qty':1,'stock':0})), icon: const Icon(Icons.add), label: const Text('Add Book Item'))),
          Row(children: [Expanded(child: TextField(controller: discount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Discount %'), onChanged: (_) => setDlg((){}))), const SizedBox(width: 8), Expanded(child: TextField(controller: gst, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'GST %'), onChanged: (_) => setDlg((){})))]),
          TextField(controller: notes, decoration: const InputDecoration(labelText: 'Notes')),
          TextField(controller: fileName, decoration: const InputDecoration(labelText: 'PDF File Name')),
          const SizedBox(height: 12), Align(alignment: Alignment.centerRight, child: Text('Grand Total: ${_money(total())}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
        ]))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          OutlinedButton.icon(onPressed: () async { try { final b = await makePdf(); await Printing.layoutPdf(name: fileName.text.trim().isEmpty ? 'Sanabil_Bill' : fileName.text.trim(), onLayout: (_) async => b); } catch (_) { _snack('Could not open print dialog'); } }, icon: const Icon(Icons.print), label: const Text('Print')),
          OutlinedButton.icon(onPressed: () async { try { final b = await makePdf(); await Printing.sharePdf(bytes: b, filename: '${fileName.text.trim().isEmpty ? 'Sanabil_Bill' : fileName.text.trim()}.pdf'); } catch (_) { _snack('Could not share PDF'); } }, icon: const Icon(Icons.share), label: const Text('Share PDF')),
          OutlinedButton.icon(onPressed: () async { try { final b = await makePdf(); final loc = await getSaveLocation(suggestedName: '${fileName.text.trim().isEmpty ? 'Sanabil_Bill' : fileName.text.trim()}.pdf', acceptedTypeGroups: const [XTypeGroup(label: 'PDF', extensions: ['pdf'])]); if (loc != null) await XFile.fromData(b, mimeType: 'application/pdf', name: '${fileName.text.trim()}.pdf').saveTo(loc.path); } catch (_) { _snack('Could not save PDF'); } }, icon: const Icon(Icons.picture_as_pdf), label: const Text('Save PDF')),
          ElevatedButton.icon(onPressed: () async {
            if (items.isEmpty || items.any((x) => (x['book'] as String).trim().isEmpty || _num(x['price']) < 0 || _num(x['qty']) < 1)) { _snack('Please check book items, prices and quantities'); return; }
            try {
              final subtotal = sub(); final dp = (double.tryParse(discount.text) ?? 0).clamp(0, 100); final gp = (double.tryParse(gst.text) ?? 0).clamp(0, 100); final da = subtotal * dp / 100; final ga = (subtotal-da) * gp / 100; final grand = subtotal-da+ga;
              await ref.update({'customer':customer.text.trim(),'customerName':customer.text.trim(),'mobile':mobile.text.trim(),'paymentMode':paymentMode,'mode':paymentMode,'date':Timestamp.fromDate(billDate),'billDate':Timestamp.fromDate(billDate),'notes':notes.text.trim(),'items':items,'subTotal':subtotal,'discountPercent':dp,'discountAmount':da,'gstPercent':gp,'gstAmount':ga,'grandTotal':grand,'totalAmount':grand,'totalQty':items.fold<int>(0,(v,x)=>v+_num(x['qty']).toInt()),'pdfFileName':fileName.text.trim(),'updatedAt':FieldValue.serverTimestamp()});
              if (ctx.mounted) Navigator.pop(ctx); if (mounted) _snack('Bill updated successfully');
            } catch (err) { _snack('Bill update failed. Please check Firestore permissions.'); }
          }, icon: const Icon(Icons.save), label: const Text('Save Bill Changes')),
        ],
      ),
    ));
    customer.dispose(); mobile.dispose(); notes.dispose(); fileName.dispose(); discount.dispose(); gst.dispose();
  }

  Future<bool> _delete(_Entry e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Delete transaction?', style: TextStyle(color: _white)),
        content: Text(
          'Voucher ${e.voucher.isEmpty ? e.ref : e.voucher} will be permanently deleted from its original record. This cannot be undone.',
          style: const TextStyle(color: _muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete', style: TextStyle(color: _red)),
          ),
        ],
      ),
    );
    if (ok != true) return false;

    try {
      if (e.id.startsWith('sales:')) {
        await _sales.doc(e.id.substring('sales:'.length)).delete();
      } else if (e.id.startsWith('order:')) {
        await FirebaseFirestore.instance
            .collection('book_orders')
            .doc(e.id.substring('order:'.length))
            .delete();
      } else {
        await _col.doc(e.id).delete();
      }
      if (_editingId == e.id && mounted) setState(_resetForm);
      if (mounted) _snack('Transaction deleted.');
      return true;
    } catch (error) {
      if (mounted) _snack('Could not delete transaction: $error');
      return false;
    }
  }

  String _firstText(Map<String, dynamic> data, List<String> keys,
      {String fallback = '—'}) {
    for (final key in keys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
    return fallback;
  }

  Future<void> _showBookSalesDetails(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> salesDocs,
      ) async {
    final rows = <Map<String, dynamic>>[];
    for (final doc in salesDocs) {
      final d = doc.data();
      final status = (d['status'] ?? '').toString().toLowerCase();
      if (status == 'cancelled' || status == 'canceled' || status == 'refunded') {
        continue;
      }
      DateTime? date;
      for (final key in ['createdAt', 'date', 'billDate', 'updatedAt']) {
        date = _dt(d[key]);
        if (date != null) break;
      }
      if (date == null || !_inPeriod(date)) continue;
      final amount = _num(d['grandTotal']) != 0
          ? _num(d['grandTotal'])
          : (_num(d['totalAmount']) != 0
          ? _num(d['totalAmount'])
          : (_num(d['total']) != 0 ? _num(d['total']) : _num(d['amount'])));
      if (amount <= 0) continue;
      rows.add({
        'id': doc.id,
        'date': date,
        'amount': amount,
        'bill': _firstText(d, ['billNumber', 'invoiceNumber', 'invoiceNo', 'billNo', 'voucherNo', 'orderId'], fallback: doc.id),
        'customer': _firstText(d, ['customerName', 'customer', 'name', 'partyName']),
      });
    }
    rows.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('Book Sales Details (${_money(rows.fold<double>(0, (s, r) => s + (r['amount'] as double)))})',
            style: const TextStyle(color: _white, fontWeight: FontWeight.w800)),
        content: SizedBox(
          width: 620,
          child: rows.isEmpty
              ? const Text('No book sales bills found for this filter.')
              : ListView.separated(
            shrinkWrap: true,
            itemCount: rows.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final r = rows[i];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Bill: ${r['bill']}',
                              style: const TextStyle(color: _white, fontWeight: FontWeight.w700)),
                          Text('${r['customer']} · ${_day(r['date'] as DateTime)}',
                              style: const TextStyle(color: _muted, fontSize: 12)),
                        ],
                      ),
                    ),
                    Text(_money(r['amount'] as double),
                        style: const TextStyle(color: _green, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Delete book sale',
                      icon: const Icon(Icons.delete_outline_rounded, color: _red),
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: dialogContext,
                          builder: (c) => AlertDialog(
                            title: const Text('Delete book sale?'),
                            content: const Text('This will permanently delete this sales record. This action cannot be undone.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                              FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          try {
                            await _sales.doc(r['id'] as String).delete();
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                            if (mounted) _snack('Book sale deleted.');
                          } catch (e) {
                            if (mounted) _snack('Could not delete book sale: $e');
                          }
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close')),
        ],
      ),
    );
  }


  // ---------- small UI pieces ----------
  InputDecoration _dec(String label) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: _muted),
    filled: true,
    fillColor: _field,
    isDense: true,
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFD8EAF0)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: kCyan),
    ),
  );

  Widget _chip(String label, bool sel, VoidCallback onTap,
      {Color color = kTeal}) {
    return ChoiceChip(
      label: Text(label),
      selected: sel,
      onSelected: (_) => onTap(),
      selectedColor: color,
      backgroundColor: _field,
      labelStyle: TextStyle(
          color: sel ? Colors.white : const Color(0xFF405A70),
          fontWeight: FontWeight.w600,
          fontSize: 13),
      side: BorderSide(color: sel ? color : const Color(0xFFD8EAF0)),
      showCheckmark: false,
    );
  }

  Widget _title(String t) => Text(t,
      style: const TextStyle(
          color: _white, fontSize: 16, fontWeight: FontWeight.w800));

  // ---------- filters ----------
  Widget _filters() {
    return PremiumGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            _chip('All Units', _unitFilter == 'all',
                    () => setState(() => _unitFilter = 'all')),
            _chip('Sanabil Books', _unitFilter == 'sanabil',
                    () => setState(() => _unitFilter = 'sanabil')),
            _chip('School', _unitFilter == 'school',
                    () => setState(() => _unitFilter = 'school')),
          ]),
          const SizedBox(height: 10),
          Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _chip('Day', _period == 'Day',
                        () => setState(() => _period = 'Day'), color: kCyan),
                _chip('Month', _period == 'Month',
                        () => setState(() => _period = 'Month'),
                    color: kCyan),
                _chip('Year', _period == 'Year',
                        () => setState(() => _period = 'Year'),
                    color: kCyan),
                _chip('All Time', _period == 'All',
                        () => setState(() => _period = 'All'),
                    color: kCyan),
                if (_period == 'Day')
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                          context: context, initialDate: _selectedDay,
                          firstDate: DateTime(2015),
                          lastDate: DateTime.now().add(const Duration(days: 365)));
                      if (picked != null) setState(() => _selectedDay = picked);
                    },
                    icon: const Icon(Icons.calendar_month_rounded, size: 17),
                    label: Text(_day(_selectedDay)),
                  ),
                if (_period != 'All' && _period != 'Day') ...[
                  IconButton(
                    onPressed: () => setState(() {
                      if (_period == 'Year') {
                        _year--;
                      } else {
                        _month = DateTime(_month.year, _month.month - 1);
                      }
                    }),
                    icon: const Icon(Icons.chevron_left_rounded, color: kCyan),
                  ),
                  Text(_periodLabel,
                      style: const TextStyle(
                          color: _white, fontWeight: FontWeight.w800)),
                  IconButton(
                    onPressed: () => setState(() {
                      if (_period == 'Year') {
                        _year++;
                      } else {
                        _month = DateTime(_month.year, _month.month + 1);
                      }
                    }),
                    icon: const Icon(Icons.chevron_right_rounded, color: kCyan),
                  ),
                ],
              ]),
        ],
      ),
    );
  }

  Future<void> _showTransactionDetails(List<_Entry> entries, String title) async {
    final sorted = [...entries]..sort((a, b) => b.date.compareTo(a.date));
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        var visible = List<_Entry>.from(sorted);
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final total = visible.fold<double>(0, (sum, e) => sum + e.amount);
            return AlertDialog(
              backgroundColor: Colors.white,
              title: Text(
                '$title (${_money(total)})',
                style: const TextStyle(color: _white, fontWeight: FontWeight.w800),
              ),
              content: SizedBox(
                width: 720,
                height: 440,
                child: visible.isEmpty
                    ? const Center(child: Text('No transactions for the selected filter.'))
                    : ListView.separated(
                  itemCount: visible.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final e = visible[i];
                    final sourceManaged = e.id.startsWith('sales:') || e.id.startsWith('order:');
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${e.category} · ${_money(e.amount)}',
                        style: const TextStyle(color: _white, fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${_day(e.date)} · ${e.party.isEmpty ? e.unit : e.party} · ${e.mode}\n${e.voucher}',
                        style: const TextStyle(color: _muted),
                      ),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (e.id.startsWith('sales:'))
                            IconButton(
                              tooltip: 'Edit bill account details',
                              icon: const Icon(Icons.edit_outlined, color: kCyan),
                              onPressed: () {
                                Navigator.pop(dialogContext);
                                _editSalesBill(e.id.substring('sales:'.length));
                              },
                            ),
                          IconButton(
                            tooltip: sourceManaged
                                ? 'Delete original ${e.id.startsWith('order:') ? 'order' : 'bill'} and transaction'
                                : 'Delete transaction',
                            icon: const Icon(Icons.delete_outline_rounded, color: _red),
                            onPressed: () async {
                              final deleted = await _delete(e);
                              if (deleted) {
                                setDialogState(() => visible.removeWhere((x) => x.id == e.id));
                              }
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
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('CLOSE'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ---------- summary ----------
  Widget _summary(double w, double income, double expense, double sales,
      double cash, double bank, List<QueryDocumentSnapshot<Map<String, dynamic>>> salesDocs,
      List<_Entry> currentEntries) {
    final net = income - expense;
    final cols = w < 600 ? 1 : (w < 900 ? 2 : (w < 1250 ? 3 : 5));
    const gap = 10.0;
    final cw = (w - gap * (cols - 1)) / cols;
    final cards = <Widget>[
      InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showTransactionDetails(currentEntries.where((e) => e.isIncome).toList(), 'Income Details'),
        child: PremiumStatCard(
          title: 'Total Income',
          value: _money(income),
          subtitle: sales > 0
              ? 'Incl. ${_money(sales)} book sales · View bills'
              : _periodLabel,
          icon: Icons.south_west_rounded,
          accent: _green,
        ),
      ),
      InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showTransactionDetails(currentEntries.where((e) => !e.isIncome).toList(), 'Expense Details'),
          child: PremiumStatCard(
            title: 'Total Expense',
            value: _money(expense),
            subtitle: _periodLabel,
            icon: Icons.north_east_rounded,
            accent: _red,
          )),
      PremiumStatCard(
        title: net < 0 ? 'Net Deficit' : 'Net Surplus',
        value: _money(net.abs()),
        subtitle: 'Income − Expense',
        icon: Icons.account_balance_rounded,
        accent: net < 0 ? _red : kCyan,
      ),
      PremiumStatCard(
        title: 'Cash Balance',
        value: _money(cash),
        subtitle: 'Recorded cash entries',
        icon: Icons.payments_rounded,
        accent: kGold,
      ),
      PremiumStatCard(
        title: 'Bank / Digital',
        value: _money(bank),
        subtitle: 'Bank, UPI, cheque, card',
        icon: Icons.account_balance_wallet_rounded,
        accent: kTeal,
      ),
    ];
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [for (final c in cards) SizedBox(width: cw, child: c)],
    );
  }

  // ---------- form ----------
  Widget _form() {
    final isInc = _type == 'income';
    return PremiumGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(_editingId == null ? 'New Entry' : 'Edit Entry'),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: _chip(
                  'Income (Receipt)',
                  isInc,
                      () => setState(() {
                    _type = 'income';
                    _category = _catsFor(_unit, _type).first;
                  }),
                  color: const Color(0xFF1FAF74)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _chip(
                  'Expense (Payment)',
                  !isInc,
                      () => setState(() {
                    _type = 'expense';
                    _category = _catsFor(_unit, _type).first;
                  }),
                  color: const Color(0xFFD64560)),
            ),
          ]),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _unit,
            dropdownColor: Colors.white,
            style: const TextStyle(color: _white),
            decoration: _dec('Account / Unit'),
            items: _unitNames.entries
                .map((e) => DropdownMenuItem(
                value: e.key, child: Text(e.value)))
                .toList(),
            onChanged: (v) => setState(() {
              _unit = v ?? _unit;
              _category = _catsFor(_unit, _type).first;
            }),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _category,
            dropdownColor: Colors.white,
            style: const TextStyle(color: _white),
            decoration: _dec('Category'),
            items: _catsFor(_unit, _type)
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) => setState(() => _category = v ?? _category),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(color: _white),
            decoration: _dec('Amount (₹)'),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _mode,
                dropdownColor: Colors.white,
                style: const TextStyle(color: _white),
                decoration: _dec('Payment Mode'),
                items: _modes
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _mode = v ?? _mode),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: _dec('Date'),
                  child: Row(children: [
                    Expanded(
                        child: Text(_day(_date),
                            style: const TextStyle(color: _white))),
                    const Icon(Icons.calendar_month_rounded,
                        color: kCyan, size: 18),
                  ]),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          TextField(
            controller: _partyCtrl,
            style: const TextStyle(color: _white),
            decoration: _dec(isInc ? 'Received From' : 'Paid To'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _refCtrl,
            style: const TextStyle(color: _white),
            decoration: _dec('Reference / Bill / Cheque No. (optional)'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteCtrl,
            style: const TextStyle(color: _white),
            decoration: _dec('Narration / Note (optional)'),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: kTeal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: Icon(
                  _editingId == null ? Icons.add_rounded : Icons.check_rounded),
              label: Text(_saving
                  ? 'Saving...'
                  : (_editingId == null ? 'Save Entry' : 'Update Entry')),
            ),
          ),
          if (_editingId != null)
            TextButton(
                onPressed: () => setState(_resetForm),
                child: const Text('Cancel edit')),
        ],
      ),
    );
  }

  // ---------- breakdown ----------
  Widget _bars(String title, Map<String, double> m, double total, Color color) {
    final list = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title,
            style: const TextStyle(
                color: _muted, fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        if (list.isEmpty)
          const Text('No entries',
              style: TextStyle(color: _muted, fontSize: 13)),
        ...list.map((e) {
          final p = total > 0 ? e.value / total : 0.0;
          return InkWell(
            onTap: () => setState(() {
              _catFilter = e.key;
              _typeFilter = title.toLowerCase() == 'income' ? 'income' : 'expense';
            }),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Flexible(child: Text(e.key, style: const TextStyle(color: _white, fontSize: 13))),
                  Text('${_money(e.value)} (${(p * 100).round()}%)', style: const TextStyle(color: _muted, fontSize: 12)),
                ]),
                const SizedBox(height: 3),
                ClipRRect(borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(value: p, minHeight: 7,
                        backgroundColor: _field, valueColor: AlwaysStoppedAnimation(color))),
              ]),
            ),
          );
        }),
      ],
    );
  }

  Widget _trendChart(List<_Entry> entries) {
    final labels = <String>[];
    final income = <double>[];
    final expense = <double>[];
    final now = DateTime.now();

    if (_chartPeriod == 'Day') {
      for (var hour = 0; hour < 24; hour++) {
        labels.add(hour.toString().padLeft(2, '0'));
        income.add(0);
        expense.add(0);
      }
    } else if (_chartPeriod == 'Month') {
      final count = DateTime(_chartMonth.year, _chartMonth.month + 1, 0).day;
      for (var day = 1; day <= count; day++) {
        labels.add('$day');
        income.add(0);
        expense.add(0);
      }
    } else {
      final start = _chartPeriod == 'Year'
          ? DateTime(_chartYear, 1)
          : DateTime(now.year, now.month - 11);
      for (var i = 0; i < 12; i++) {
        final d = DateTime(start.year, start.month + i);
        labels.add(_months[d.month - 1].substring(0, 3));
        income.add(0);
        expense.add(0);
      }
    }

    int indexFor(DateTime d) {
      if (_chartPeriod == 'Day') {
        if (d.year != _chartDay.year ||
            d.month != _chartDay.month ||
            d.day != _chartDay.day) return -1;
        return d.hour;
      }
      if (_chartPeriod == 'Month') {
        if (d.year != _chartMonth.year || d.month != _chartMonth.month) {
          return -1;
        }
        return d.day - 1;
      }
      final start = _chartPeriod == 'Year'
          ? DateTime(_chartYear, 1)
          : DateTime(now.year, now.month - 11);
      final idx = (d.year - start.year) * 12 + d.month - start.month;
      return idx >= 0 && idx < 12 ? idx : -1;
    }

    for (final entry in entries) {
      final index = indexFor(entry.date);
      if (index < 0 || index >= labels.length) continue;
      if (entry.isIncome) {
        income[index] += entry.amount;
      } else {
        expense[index] += entry.amount;
      }
    }

    final maxValue = [...income, ...expense]
        .fold<double>(0, (max, value) => value > max ? value : max);
    final scale = maxValue > 0 ? maxValue : 1.0;
    final dense = labels.length > 20;
    final itemWidth = dense ? 34.0 : 48.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title('Income & Expense Trend'),
        const SizedBox(height: 4),
        Text(
          _chartPeriod == 'Day'
              ? 'Hourly comparison'
              : _chartPeriod == 'Month'
              ? 'Daily comparison'
              : 'Monthly comparison',
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _legendDot(_green, 'Income'),
            const SizedBox(width: 16),
            _legendDot(_red, 'Expense'),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 205,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: List.generate(labels.length, (index) {
                final incomeHeight = maxValue == 0
                    ? 0.0
                    : 138.0 * income[index] / scale;
                final expenseHeight = maxValue == 0
                    ? 0.0
                    : 138.0 * expense[index] / scale;

                final periodDate = _chartPeriod == 'Year'
                    ? DateTime(_chartYear, index + 1)
                    : DateTime(now.year, now.month - 11 + index);
                final periodText = _chartPeriod == 'Day'
                    ? '${_day(_chartDay)} at ${labels[index]}:00'
                    : _chartPeriod == 'Month'
                    ? '${labels[index]} ${_months[_chartMonth.month - 1]} ${_chartMonth.year}'
                    : '${labels[index]} ${periodDate.year}';

                return SizedBox(
                  width: itemWidth,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () {
                      final selected = entries
                          .where((entry) => indexFor(entry.date) == index)
                          .toList();
                      _showTransactionDetails(selected, periodText);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(
                        children: [
                          Expanded(
                            child: Tooltip(
                              message:
                              '$periodText\nIncome: ${_money(income[index])}\nExpense: ${_money(expense[index])}',
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: _chartBar(incomeHeight, _green),
                                  ),
                                  const SizedBox(width: 3),
                                  Expanded(
                                    child: _chartBar(expenseHeight, _red),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            labels[index],
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: TextStyle(
                              color: _muted,
                              fontSize: dense ? 9 : 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        if (maxValue == 0)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'No income or expense transactions for this period.',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _chartBar(double height, Color color) => Align(
    alignment: Alignment.bottomCenter,
    child: Container(
      height: height <= 0 ? 0 : (height < 2 ? 2 : height),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .85),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
      ),
    ),
  );

  Widget _legendDot(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 9, height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
    ],
  );

  Widget _breakdown(Map<String, double> inc, double incTotal,
      Map<String, double> exp, double expTotal, List<_Entry> chartEntries,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> salesDocs) {
    Widget periodChip(String label) => _chip(
        label, _chartPeriod == label, () => setState(() => _chartPeriod = label),
        color: kCyan);
    return PremiumGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(child: _title('Category Summary')),
            Text(_chartPeriodLabel,
                style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 4, children: [
            periodChip('Day'), periodChip('Month'), periodChip('Year'), periodChip('All'),
            if (_chartPeriod == 'Day')
              OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(context: context, initialDate: _chartDay,
                        firstDate: DateTime(2015), lastDate: DateTime.now().add(const Duration(days: 365)));
                    if (d != null) setState(() => _chartDay = d);
                  }, icon: const Icon(Icons.calendar_month_rounded, size: 16),
                  label: Text(_day(_chartDay))),
            if (_chartPeriod == 'Month')
              Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(visualDensity: VisualDensity.compact, onPressed: () => setState(() => _chartMonth = DateTime(_chartMonth.year, _chartMonth.month - 1)), icon: const Icon(Icons.chevron_left, color: kCyan)),
                DropdownButton<int>(value: _chartMonth.month, underline: const SizedBox.shrink(), dropdownColor: Colors.white,
                    items: List.generate(12, (i) => DropdownMenuItem(value: i + 1, child: Text(_months[i]))),
                    onChanged: (v) { if (v != null) setState(() => _chartMonth = DateTime(_chartMonth.year, v)); }),
                DropdownButton<int>(value: _chartMonth.year, underline: const SizedBox.shrink(), dropdownColor: Colors.white,
                    items: List.generate(DateTime.now().year - 2014, (i) => DateTime.now().year - i).map((y) => DropdownMenuItem(value: y, child: Text('$y'))).toList(),
                    onChanged: (v) { if (v != null) setState(() => _chartMonth = DateTime(v, _chartMonth.month)); }),
                IconButton(visualDensity: VisualDensity.compact, onPressed: () => setState(() => _chartMonth = DateTime(_chartMonth.year, _chartMonth.month + 1)), icon: const Icon(Icons.chevron_right, color: kCyan)),
              ]),
            if (_chartPeriod == 'Year')
              Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(visualDensity: VisualDensity.compact, onPressed: () => setState(() => _chartYear--), icon: const Icon(Icons.chevron_left, color: kCyan)),
                DropdownButton<int>(value: _chartYear, underline: const SizedBox.shrink(), dropdownColor: Colors.white,
                    items: List.generate(DateTime.now().year - 2014, (i) => DateTime.now().year - i).map((y) => DropdownMenuItem(value: y, child: Text('$y'))).toList(),
                    onChanged: (v) { if (v != null) setState(() => _chartYear = v); }),
                IconButton(visualDensity: VisualDensity.compact, onPressed: () => setState(() => _chartYear++), icon: const Icon(Icons.chevron_right, color: kCyan)),
              ]),
          ]),
          const SizedBox(height: 10),
          _trendChart(chartEntries),
          const SizedBox(height: 16),
          _bars('INCOME', inc, incTotal, _green),
          const SizedBox(height: 14),
          _bars('EXPENSE', exp, expTotal, _red),
        ],
      ),
    );
  }

  // ---------- ledger ----------
  Widget _ledgerRow(_Entry e, bool wide) {
    final color = e.isIncome ? _green : _red;
    final amt = Text('${e.isIncome ? '+' : '−'}${_money(e.amount)}',
        style: TextStyle(color: color, fontWeight: FontWeight.w800));
    final details = [e.party, e.note, if (e.ref.isNotEmpty) 'Ref: ${e.ref}']
        .where((s) => s.isNotEmpty)
        .join(' · ');
    final actions = e.id.startsWith('order:')
        ? const Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Icon(Icons.link_rounded, color: kCyan, size: 18))
        : Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(
        tooltip: e.id.startsWith('sales:') ? 'Edit bill account details' : 'Edit entry',
        visualDensity: VisualDensity.compact,
        onPressed: () => e.id.startsWith('sales:') ? _editSalesBill(e.id.substring('sales:'.length)) : _startEdit(e),
        icon: const Icon(Icons.edit_outlined, color: kCyan, size: 19)),
      IconButton(visualDensity: VisualDensity.compact, onPressed: () => _delete(e), icon: const Icon(Icons.delete_outline_rounded, color: _muted, size: 19)),
    ]);
    final unitShort = e.unit == 'school' ? 'School' : 'Book Shop';

    final body = wide
        ? Row(children: [
      SizedBox(
          width: 92,
          child: Text(_day(e.date),
              style: const TextStyle(color: _white, fontSize: 12))),
      SizedBox(
          width: 130,
          child: Text(e.voucher,
              style: const TextStyle(color: _muted, fontSize: 12))),
      SizedBox(
          width: 80,
          child: Text(unitShort,
              style: const TextStyle(color: _muted, fontSize: 12))),
      Expanded(
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(e.category,
                  style: const TextStyle(
                      color: _white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13)),
              if (details.isNotEmpty)
                Text(details,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 12)),
            ]),
      ),
      SizedBox(
          width: 100,
          child: Text(e.mode,
              style: const TextStyle(color: _muted, fontSize: 12))),
      SizedBox(
          width: 130,
          child: Align(alignment: Alignment.centerRight, child: amt)),
      actions,
    ])
        : Row(children: [
      Expanded(
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(e.category,
                  style: const TextStyle(
                      color: _white, fontWeight: FontWeight.w700)),
              Text('${_day(e.date)} · $unitShort · ${e.mode}',
                  style: const TextStyle(color: _muted, fontSize: 12)),
              if (details.isNotEmpty)
                Text(details,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 12)),
              if (e.voucher.isNotEmpty)
                Text(e.voucher,
                    style: const TextStyle(color: _muted, fontSize: 11)),
            ]),
      ),
      Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [amt, actions]),
    ]);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration:
      const BoxDecoration(border: Border(bottom: BorderSide(color: _line))),
      child: body,
    );
  }


  Future<void> _printAccountReport(
      List<_Entry> rows, {
        required bool savePdf,
      }) async {
    if (rows.isEmpty) {
      if (mounted) _snack('No account entries available for this report.');
      return;
    }

    final sorted = [...rows]..sort((a, b) => a.date.compareTo(b.date));
    final income = sorted
        .where((e) => e.isIncome)
        .fold<double>(0, (sum, e) => sum + e.amount);
    final expense = sorted
        .where((e) => !e.isIncome)
        .fold<double>(0, (sum, e) => sum + e.amount);
    final net = income - expense;

    final doc = pw.Document();
    final now = DateTime.now();
    final periodLabel = _period == 'All'
        ? 'All Time'
        : _period == 'Year'
        ? 'Year: $_year'
        : _period == 'Day'
        ? 'Date: ${_day(_selectedDay)}'
        : 'Month: ${_months[_month.month - 1]} ${_month.year}';
    final unitLabel = _unitFilter == 'all'
        ? 'All Units'
        : (_unitNames[_unitFilter] ?? _unitFilter);
    final fileDate =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final filename = 'Sanabil_Accounts_Report_$fileDate.pdf';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Text(
            'MARKAZ SANABILUL ULOOM',
            style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text('Accounts Report',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Text('$unitLabel  |  $periodLabel  |  Printed: ${_day(now)}'),
          pw.SizedBox(height: 12),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Total Income: Rs. ${income.toStringAsFixed(2)}'),
              pw.Text('Total Expense: Rs. ${expense.toStringAsFixed(2)}'),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              '${net < 0 ? 'Net Deficit' : 'Net Surplus'}: Rs. ${net.abs().toStringAsFixed(2)}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Date', 'Voucher', 'Type', 'Unit', 'Category / Details',
              'Party', 'Mode', 'Amount',
            ],
            data: sorted.map((e) {
              final unitName = _unitNames[e.unit] ?? e.unit;
              final details = [e.ref, e.note]
                  .where((v) => v.trim().isNotEmpty)
                  .join(' | ');
              return [
                _day(e.date),
                e.voucher.isEmpty ? '-' : e.voucher,
                e.isIncome ? 'Income' : 'Expense',
                unitName,
                [e.category, if (details.isNotEmpty) details].join('\n'),
                e.party.isEmpty ? '-' : e.party,
                e.mode,
                'Rs. ${e.amount.toStringAsFixed(2)}',
              ];
            }).toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 7),
            cellStyle: const pw.TextStyle(fontSize: 6.5),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellAlignment: pw.Alignment.centerLeft,
            cellPadding: const pw.EdgeInsets.all(4),
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
          ),
          pw.SizedBox(height: 24),
          pw.Text('Authorized Signature: ____________________',
              style: const pw.TextStyle(fontSize: 9)),
        ],
      ),
    );

    try {
      final bytes = await doc.save();
      if (savePdf) {
        await Printing.sharePdf(bytes: bytes, filename: filename);
        if (mounted) _snack('Accounts PDF is ready to save/share.');
      } else {
        await Printing.layoutPdf(onLayout: (_) async => bytes, name: filename);
      }
    } catch (e) {
      if (mounted) _snack('Could not create Accounts report: $e');
    }
  }

  Widget _ledger(
      List<_Entry> rows, bool wide, double inc, double exp, int totalAll) {
    const maxRows = 150;
    final shown = rows.length > maxRows ? rows.sublist(0, maxRows) : rows;
    return PremiumGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _title('Ledger (${rows.length} entries)')),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: rows.isNotEmpty
                        ? () => _printAccountReport(rows, savePdf: true)
                        : null,
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                    label: const Text('Save PDF'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kCyan,
                      side: const BorderSide(color: kCyan),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: rows.isNotEmpty
                        ? () => _printAccountReport(rows, savePdf: false)
                        : null,
                    icon: const Icon(Icons.print_rounded, size: 18),
                    label: const Text('Print Report'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kCyan,
                      side: const BorderSide(color: kCyan),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _chip('All', _typeFilter == 'all',
                        () => setState(() => _typeFilter = 'all')),
                _chip('Income', _typeFilter == 'income',
                        () => setState(() => _typeFilter = 'income'),
                    color: const Color(0xFF1FAF74)),
                _chip('Expense', _typeFilter == 'expense',
                        () => setState(() => _typeFilter = 'expense'),
                    color: const Color(0xFFD64560)),
                DropdownButton<String>(
                  value: _catFilter,
                  dropdownColor: Colors.white,
                  style: const TextStyle(color: kCyan, fontSize: 13),
                  underline: const SizedBox.shrink(),
                  items: ['All', ..._allCats]
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setState(() => _catFilter = v ?? 'All'),
                ),
              ]),
          const SizedBox(height: 10),
          TextField(
            controller: _searchCtrl,
            style: const TextStyle(color: _white),
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            decoration: _dec('Search party, voucher, note...').copyWith(
              prefixIcon: const Icon(Icons.search, color: _muted),
            ),
          ),
          const SizedBox(height: 8),
          if (wide)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                SizedBox(
                    width: 92,
                    child: Text('DATE',
                        style: TextStyle(
                            color: _muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w800))),
                SizedBox(
                    width: 130,
                    child: Text('VOUCHER',
                        style: TextStyle(
                            color: _muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w800))),
                SizedBox(
                    width: 80,
                    child: Text('UNIT',
                        style: TextStyle(
                            color: _muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w800))),
                Expanded(
                    child: Text('CATEGORY / DETAILS',
                        style: TextStyle(
                            color: _muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w800))),
                SizedBox(
                    width: 100,
                    child: Text('MODE',
                        style: TextStyle(
                            color: _muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w800))),
                SizedBox(
                    width: 130,
                    child: Align(
                        alignment: Alignment.centerRight,
                        child: Text('AMOUNT',
                            style: TextStyle(
                                color: _muted,
                                fontSize: 11,
                                fontWeight: FontWeight.w800)))),
                SizedBox(width: 84),
              ]),
            ),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    totalAll == 0
                        ? 'No entries have been saved yet.'
                        : '$totalAll saved entries exist, but none match the current filters.',
                    style: const TextStyle(color: _muted),
                  ),
                  if (totalAll > 0)
                    TextButton(
                        onPressed: _resetFilters,
                        child: const Text('Show all entries')),
                ],
              ),
            ),
          ...shown.map((e) => _ledgerRow(e, wide)),
          if (rows.length > maxRows)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                  'Showing the latest 150 entries. Use filters or search to narrow down.',
                  style: TextStyle(color: _muted, fontSize: 12)),
            ),
          if (rows.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text('Income ${_money(inc)}',
                  style: const TextStyle(
                      color: _green, fontWeight: FontWeight.w700)),
              const SizedBox(width: 16),
              Text('Expense ${_money(exp)}',
                  style: const TextStyle(
                      color: _red, fontWeight: FontWeight.w700)),
            ]),
          ],
        ],
      ),
    );
  }

  // ---------- build ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: PremiumPageEntry(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _col.snapshots(),
            builder: (context, snap) {
              if (snap.hasError) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Could not load accounts. Please check the Firestore rules for the "account_entries" collection.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _muted),
                    ),
                  ),
                );
              }
              if (!snap.hasData) {
                return const Center(
                    child: CircularProgressIndicator(color: kCyan));
              }
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _sales.snapshots(),
                builder: (context, invSnap) =>
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance.collection('book_orders').snapshots(),
                      builder: (context, orderSnap) => _page(
                        snap.data!.docs,
                        invSnap.data?.docs ?? [],
                        orderSnap.data?.docs ?? [],
                      ),
                    ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _page(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> salesDocs,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> orderDocs,
      ) {
    final all = <_Entry>[];
    for (final d in docs) {
      final e = _parse(d);
      if (e != null) all.add(e);
    }

    // Build one unified transaction list from manual Accounts entries,
    // Billing sales and verified Book Order payments. Every widget below
    // (totals, category summary, graph and ledger) uses this same list.
    final unified = <_Entry>[...all];
    if (_unitFilter != 'school') {
      for (final doc in salesDocs) {
        final d = doc.data();
        final status = (d['status'] ?? '').toString().toLowerCase();
        if (['cancelled', 'canceled', 'refunded'].contains(status)) continue;
        DateTime? date;
        for (final k in ['createdAt', 'date', 'billDate', 'updatedAt']) {
          date = _dt(d[k]); if (date != null) break;
        }
        if (date == null) continue;
        final amount = _num(d['grandTotal']) > 0 ? _num(d['grandTotal']) :
        (_num(d['totalAmount']) > 0 ? _num(d['totalAmount']) :
        (_num(d['total']) > 0 ? _num(d['total']) : _num(d['amount'])));
        if (amount <= 0) continue;
        unified.add(_Entry(id: 'sales:${doc.id}', type: 'income', unit: 'sanabil',
            category: 'Book Sales (Billing)', mode: (d['paymentMode'] ?? d['mode'] ?? 'Bank Transfer').toString(),
            party: (d['customerName'] ?? d['customer'] ?? d['name'] ?? '').toString(),
            ref: doc.id, voucher: (d['billNumber'] ?? d['invoiceNumber'] ?? d['billNo'] ?? doc.id).toString(),
            note: 'Billing sale', amount: amount, date: date,
            recorded: _dt(d['createdAt']) ?? date));
      }
      for (final doc in orderDocs) {
        final d = doc.data();
        final ps = (d['paymentStatus'] ?? '').toString().toLowerCase();
        if (ps != 'verified' && ps != 'paid') continue;
        final st = (d['status'] ?? '').toString().toLowerCase();
        if (['cancelled', 'canceled', 'refunded'].contains(st)) continue;
        DateTime? date;
        for (final k in ['paymentVerifiedAt', 'paidAt', 'paymentDate', 'updatedAt', 'createdAt', 'date']) {
          date = _dt(d[k]); if (date != null) break;
        }
        if (date == null) continue;
        final amount = _num(d['paidAmount']) > 0 ? _num(d['paidAmount']) :
        (_num(d['totalAmount']) > 0 ? _num(d['totalAmount']) :
        (_num(d['amount']) > 0 ? _num(d['amount']) : _num(d['grandTotal'])));
        if (amount <= 0) continue;
        unified.add(_Entry(id: 'order:${doc.id}', type: 'income', unit: 'sanabil',
            category: 'Book Orders', mode: (d['paymentMethod'] ?? d['paymentMode'] ?? 'Bank Transfer').toString(),
            party: (d['customerName'] ?? d['customer'] ?? d['name'] ?? '').toString(),
            ref: doc.id, voucher: (d['orderNumber'] ?? d['orderId'] ?? doc.id).toString(),
            note: 'Verified Book Order payment', amount: amount, date: date,
            recorded: _dt(d['paymentVerifiedAt']) ?? date));
      }
    }
    final scope = unified.where((e) =>
    (_unitFilter == 'all' || e.unit == _unitFilter) && _inPeriod(e.date)).toList();
    final chartScope = unified.where((e) =>
    (_unitFilter == 'all' || e.unit == _unitFilter) && _inChartPeriod(e.date)).toList();
    final incBy = <String, double>{};
    final expBy = <String, double>{};
    double income = 0, expense = 0, cash = 0, bank = 0;
    double chartIncome = 0, chartExpense = 0;
    for (final e in scope) {
      if (e.isIncome) { income += e.amount; } else { expense += e.amount; }
      final signed = e.isIncome ? e.amount : -e.amount;
      if (e.mode.toLowerCase() == 'cash') { cash += signed; } else { bank += signed; }
    }
    for (final e in chartScope) {
      if (e.isIncome) { chartIncome += e.amount; incBy[e.category] = (incBy[e.category] ?? 0) + e.amount; }
      else { chartExpense += e.amount; expBy[e.category] = (expBy[e.category] ?? 0) + e.amount; }
    }

    // ledger = scope + type/category/search filters
    final rows = scope.where((e) {
      if (_typeFilter != 'all' && e.type != _typeFilter) return false;
      if (_catFilter != 'All' && e.category != _catFilter) return false;
      if (_query.isNotEmpty) {
        final hay = '${e.party} ${e.note} ${e.voucher} ${e.ref} ${e.category}'
            .toLowerCase();
        if (!hay.contains(_query)) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) {
        final c = b.date.compareTo(a.date);
        return c != 0 ? c : b.recorded.compareTo(a.recorded);
      });

    double lInc = 0, lExp = 0;
    for (final e in rows) {
      if (e.isIncome) {
        lInc += e.amount;
      } else {
        lExp += e.amount;
      }
    }

    return LayoutBuilder(builder: (context, c) {
      final pad = c.maxWidth < 600 ? 12.0 : 24.0;
      final w = c.maxWidth - pad * 2;
      final twoCol = w >= 1000;
      return SingleChildScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PremiumPageHeader(
              title: 'Accounts',
              subtitle:
              'Income, expenses and ledger for Sanabil Books  and School',
              icon: Icons.account_balance_wallet_rounded,
            ),
            const SizedBox(height: 12),
            _filters(),
            const SizedBox(height: 12),
            _summary(w, income, expense, 0, cash, bank, salesDocs, scope),
            const SizedBox(height: 12),
            if (twoCol)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: _form()),
                  const SizedBox(width: 12),
                  Expanded(
                      flex: 6,
                      child: _breakdown(incBy, chartIncome, expBy, chartExpense, chartScope, salesDocs)),
                ],
              )
            else ...[
              _form(),
              const SizedBox(height: 12),
              _breakdown(incBy, chartIncome, expBy, chartExpense, chartScope, salesDocs),
            ],
            const SizedBox(height: 12),
            _ledger(rows, w >= 900, lInc, lExp, unified.length),
            const SizedBox(height: 20),
          ],
        ),
      );
    });
  }
}
