import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

class AdvertisementsScreen extends StatefulWidget {
  const AdvertisementsScreen({super.key});

  @override
  State<AdvertisementsScreen> createState() => _AdvertisementsScreenState();
}

class _AdvertisementsScreenState extends State<AdvertisementsScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final TextEditingController _title = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _offerValue = TextEditingController();
  final TextEditingController _offerLabel = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String? _bookId; // Legacy/single-book compatibility
  final Set<String> _bookIds = <String>{};
  bool _offerEnabled = false;
  bool _selectAllBooks = false; // Include future books added to Firestore
  String _offerType = 'percentage'; // percentage or fixed

  String? _editingId;
  String? _existingImageBase64;
  Uint8List? _imageBytes;
  String? _imageName;
  bool _active = true;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _offerValue.dispose();
    _offerLabel.dispose();
    super.dispose();
  }

  Future<void> _chooseImage(StateSetter dialogSetState) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (file == null) return;

      final Uint8List original = await file.readAsBytes();
      final Uint8List compressed = _compressImage(original);

      if (compressed.length > 650 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Image valare valuthaanu. Cheriya banner image select cheyyuka.'),
            ),
          );
        }
        return;
      }

      if (!mounted) return;
      setState(() {
        _imageBytes = compressed;
        _imageName = file.name;
      });
      dialogSetState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Image open cheyyaan kazhinjilla: $e')),
        );
      }
    }
  }

  Uint8List _compressImage(Uint8List bytes) {
    final img.Image? decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw Exception('Unsupported image format');
    }

    img.Image resized = decoded;
    if (decoded.width > 1200) {
      resized = img.copyResize(decoded, width: 1200);
    }

    for (final int quality in <int>[78, 68, 58, 48, 38]) {
      final Uint8List jpg = Uint8List.fromList(
        img.encodeJpg(resized, quality: quality),
      );
      if (jpg.length <= 650 * 1024) return jpg;
    }

    resized = img.copyResize(resized, width: 800);
    return Uint8List.fromList(img.encodeJpg(resized, quality: 35));
  }

  void _reset() {
    _title.clear();
    _description.clear();
    _bookId = null;
    _bookIds.clear();
    _offerEnabled = false;
    _selectAllBooks = false;
    _offerType = 'percentage';
    _offerValue.clear();
    _offerLabel.clear();
    _editingId = null;
    _existingImageBase64 = null;
    _imageBytes = null;
    _imageName = null;
    _active = true;
  }

  Future<void> _create() async {
    _reset();
    if (mounted) setState(() {});
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _formDialog(),
    );
  }

  Future<void> _edit(String id, Map<String, dynamic> data) async {
    _title.text = (data['title'] ?? '').toString();
    _description.text = (data['description'] ?? '').toString();
    _offerValue.text = (data['offerValue'] ?? '').toString();
    _offerLabel.text = (data['offerLabel'] ?? '').toString();

    setState(() {
      _editingId = id;
      _bookId = data['bookId']?.toString();
      _bookIds
        ..clear()
        ..addAll((data['bookIds'] is List
            ? (data['bookIds'] as List).map((e) => e.toString())
            : <String>[]));
      if (_bookIds.isEmpty && (_bookId ?? '').isNotEmpty) _bookIds.add(_bookId!);
      _offerEnabled = data['offerEnabled'] == true;
      _selectAllBooks = data['selectAllBooks'] == true;
      _offerType = (data['offerType'] ?? 'percentage').toString();
      if (!<String>['percentage', 'fixed'].contains(_offerType)) _offerType = 'percentage';
      _existingImageBase64 = data['imageBase64']?.toString();
      _imageBytes = null;
      _imageName = null;
      _active = data['active'] == true;
    });

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _formDialog(),
    );
  }

  Widget _formDialog() {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    const navy = Color(0xFF10233F);
    const teal = Color(0xFF08AEBB);
    const paleCyan = Color(0xFFF1FAFC);
    const border = Color(0xFFD5E5EA);

    InputDecoration fieldDecoration(String label, {String? hint}) {
      return InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(
          color: Color(0xFF607589),
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: const TextStyle(color: Color(0xFF8A9AA8)),
        filled: true,
        fillColor: paleCyan,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: teal, width: 1.5),
        ),
      );
    }

    return StatefulBuilder(
      builder: (dialogContext, dialogSetState) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        insetPadding: EdgeInsets.symmetric(
          horizontal: screenWidth < 600 ? 12 : 40,
          vertical: 18,
        ),
        titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
        contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
        actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: border),
        ),
        title: Text(
          _editingId == null ? 'Create Advertisement' : 'Edit Advertisement',
          style: const TextStyle(
            color: navy,
            fontSize: 21,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: SizedBox(
          width: screenWidth < 600 ? screenWidth - 56 : 520,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: screenHeight * 0.68,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  TextField(
                    controller: _title,
                    style: const TextStyle(
                      color: navy,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: fieldDecoration('Advertisement title'),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _description,
                    maxLines: 3,
                    minLines: 2,
                    style: const TextStyle(
                      color: navy,
                      fontSize: 14,
                    ),
                    decoration: fieldDecoration(
                      'Description (optional)',
                    ),
                  ),
                  const SizedBox(height: 14),
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _db.collection('books').snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Text('Books load cheyyaan kazhinjilla.',
                            style: TextStyle(color: Colors.red));
                      }
                      final books = snapshot.data?.docs ??
                          <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                      if (!snapshot.hasData) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: paleCyan,
                          border: Border.all(color: border),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Select book(s) for this advertisement',
                                style: const TextStyle(color: navy, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            Text(
                              'Book list updates automatically when new books are added.',
                              style: const TextStyle(color: Color(0xFF607589), fontSize: 11),
                            ),
                            const SizedBox(height: 8),
                            CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              activeColor: teal,
                              value: _selectAllBooks,
                              title: const Text(
                                'Include ALL books (including future books)',
                                style: TextStyle(color: navy, fontSize: 13, fontWeight: FontWeight.w700),
                              ),
                              subtitle: const Text(
                                'New books added later will also be included in this advertisement.',
                                style: TextStyle(color: Color(0xFF607589), fontSize: 11),
                              ),
                              onChanged: (checked) {
                                setState(() {
                                  _selectAllBooks = checked == true;
                                  if (_selectAllBooks) {
                                    _bookIds
                                      ..clear()
                                      ..addAll(books.map((book) => book.id));
                                    _bookId = _bookIds.isEmpty ? null : _bookIds.first;
                                  }
                                });
                                dialogSetState(() {});
                              },
                            ),
                            if (!_selectAllBooks)
                              Row(
                                children: [
                                  TextButton(
                                    onPressed: () {
                                      setState(() {
                                        _bookIds
                                          ..clear()
                                          ..addAll(books.map((book) => book.id));
                                        _bookId = _bookIds.isEmpty ? null : _bookIds.first;
                                      });
                                      dialogSetState(() {});
                                    },
                                    child: const Text('Select all currently listed'),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      setState(() {
                                        _bookIds.clear();
                                        _bookId = null;
                                      });
                                      dialogSetState(() {});
                                    },
                                    child: const Text('Clear'),
                                  ),
                                ],
                              ),
                            Text(
                              '${_selectAllBooks ? 'All current and future books' : '${_bookIds.length} book(s) selected'}',
                              style: const TextStyle(color: Color(0xFF087F8C), fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            if (!_selectAllBooks) ...books.map((book) {
                              final bookData = book.data();
                              final bookName = (bookData['name'] ?? bookData['Book Name'] ?? book.id).toString();
                              return CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                activeColor: teal,
                                value: _bookIds.contains(book.id),
                                title: Text(bookName, style: const TextStyle(color: navy, fontSize: 13)),
                                onChanged: (checked) {
                                  setState(() {
                                    if (checked == true) {
                                      _bookIds.add(book.id);
                                    } else {
                                      _bookIds.remove(book.id);
                                    }
                                    _bookId = _bookIds.isEmpty ? null : _bookIds.first;
                                  });
                                  dialogSetState(() {});
                                },
                              );
                            }),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  const Text(
                    'Customer taps this ad and the selected books will be added directly to the order.',
                    style: TextStyle(color: Color(0xFF607589), fontSize: 12, height: 1.35),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: paleCyan,
                      border: Border.all(color: border),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeColor: teal,
                          title: const Text('Add Offer / Discount', style: TextStyle(color: navy, fontWeight: FontWeight.w700)),
                          value: _offerEnabled,
                          onChanged: (v) { setState(() => _offerEnabled = v); dialogSetState(() {}); },
                        ),
                        if (_offerEnabled) ...[
                          TextField(controller: _offerLabel, style: const TextStyle(color: navy),
                              decoration: fieldDecoration('Offer title', hint: 'Special Offer / Limited Time')),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            value: _offerType,
                            decoration: fieldDecoration('Discount type'),
                            items: const [
                              DropdownMenuItem(value: 'percentage', child: Text('Percentage (%)')),
                              DropdownMenuItem(value: 'fixed', child: Text('Fixed amount (₹)')),
                            ],
                            onChanged: (v) { if (v != null) { setState(() => _offerType = v); dialogSetState(() {}); } },
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _offerValue,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: const TextStyle(color: navy),
                            decoration: fieldDecoration(_offerType == 'percentage' ? 'Discount percentage' : 'Discount amount (₹)'),
                          ),
                          const SizedBox(height: 6),
                          const Text('Percentage discount applies to each book. Fixed discount is deducted once from the combined book total.',
                              style: TextStyle(color: Color(0xFF607589), fontSize: 12)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF087F8C),
                        side: const BorderSide(color: border),
                        backgroundColor: paleCyan,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                      onPressed:
                      _saving ? null : () => _chooseImage(dialogSetState),
                      icon: const Icon(Icons.image_outlined),
                      label: Flexible(
                        child: Text(
                          _imageName ??
                              (_existingImageBase64 == null
                                  ? 'Choose banner image'
                                  : 'Change banner image'),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                  if (_imageBytes != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          _imageBytes!,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.contain,
                        ),
                      ),
                    )
                  else if ((_existingImageBase64 ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: _base64Image(
                          _existingImageBase64!,
                          height: 150,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: teal,
                    title: const Text(
                      'Show on customer order page',
                      style: TextStyle(
                        color: navy,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    value: _active,
                    onChanged: _saving
                        ? null
                        : (value) {
                      setState(() => _active = value);
                      dialogSetState(() {});
                    },
                    subtitle: const Text(
                      'Turn off to hide this advertisement without deleting it.',
                      style: TextStyle(
                        color: Color(0xFF607589),
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Banner image is compressed and saved in Firestore. Keep it under 650 KB.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF607589),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(dialogContext),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF607589),
              textStyle: const TextStyle(fontWeight: FontWeight.w600),
            ),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF087F8C),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 13,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
            ),
            onPressed: _saving
                ? null
                : () async {
              final bool saved = await _save();
              if (saved && dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
            },
            icon: _saving
                ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Saving...' : 'Save Advertisement'),
          ),
        ],
      ),
    );
  }

  Future<bool> _save() async {
    if (_title.text.trim().isEmpty ||
        (_imageBytes == null && (_existingImageBase64 ?? '').isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Enter a title and choose an image.')),
      );
      return false;
    }

    if (!_selectAllBooks && _bookIds.isEmpty && (_bookId ?? '').isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one book for this advertisement.')),
      );
      return false;
    }

    if (_offerEnabled) {
      final offer = double.tryParse(_offerValue.text.trim());
      if (offer == null || offer <= 0 ||
          (_offerType == 'percentage' && offer > 100)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a valid offer value (percentage up to 100).')),
        );
        return false;
      }
    }

    if (_imageBytes != null && _imageBytes!.length > 650 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
            Text('Image valare valuthaanu. Vere image select cheyyuka.')),
      );
      return false;
    }

    setState(() => _saving = true);
    try {
      final Map<String, dynamic> data = <String, dynamic>{
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'bookId': _bookIds.isEmpty ? _bookId : _bookIds.first,
        'bookIds': _bookIds.toList(),
        'selectAllBooks': _selectAllBooks,
        'offerEnabled': _offerEnabled,
        'offerType': _offerType,
        'offerValue': _offerEnabled ? (double.tryParse(_offerValue.text.trim()) ?? 0) : 0,
        'offerLabel': _offerEnabled ? _offerLabel.text.trim() : '',
        'imageBase64': _imageBytes == null
            ? _existingImageBase64
            : base64Encode(_imageBytes!),
        'active': _active,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (_editingId == null) {
        data['createdAt'] = FieldValue.serverTimestamp();
        await _db.collection('advertisements').add(data);
      } else {
        await _db.collection('advertisements').doc(_editingId).update(data);
      }

      if (!mounted) return true;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Advertisement saved successfully.')),
      );
      setState(() => _saving = false);
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save advertisement: $e')),
        );
        setState(() => _saving = false);
      }
      return false;
    }
  }

  Future<void> _delete(String id) async {
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete advertisement?'),
        content: const Text(
            'This advertisement will be removed from the customer order page.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true) return;

    try {
      await _db.collection('advertisements').doc(id).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Advertisement deleted.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete cheyyaan kazhinjilla: $e')),
        );
      }
    }
  }

  Widget _base64Image(String value, {double? height}) {
    try {
      return Image.memory(
        base64Decode(value),
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined),
      );
    } catch (_) {
      return const Icon(Icons.broken_image_outlined);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isMobile = constraints.maxWidth < 700;

        return Scaffold(
          backgroundColor: const Color(0xFFFFFFFF),
          body: Padding(
            padding: EdgeInsets.all(isMobile ? 12 : 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (isMobile) ...<Widget>[
                  const Text(
                    'Advertisements',
                    style: TextStyle(
                      color: Color(0xFF10233F),
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Manage the banners shown on the customer order page.',
                    style: TextStyle(color: Color(0xFF52677C)),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _create,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Advertisement'),
                    ),
                  ),
                ] else
                  Row(
                    children: <Widget>[
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Advertisements',
                              style: TextStyle(
                                color: Color(0xFF10233F),
                                fontSize: 27,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'Manage the banners shown on the customer order page.',
                              style: TextStyle(color: Color(0xFF52677C)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        onPressed: _create,
                        icon: const Icon(Icons.add),
                        label: const Text('Add Advertisement'),
                      ),
                    ],
                  ),
                const SizedBox(height: 20),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _db.collection('advertisements').snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                          child: SingleChildScrollView(
                            child: Text(
                              'Could not load advertisements: ${snapshot.error}',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = snapshot.data!.docs.toList()
                        ..sort((a, b) {
                          final av = a.data()['createdAt'];
                          final bv = b.data()['createdAt'];
                          final ad = av is Timestamp ? av : Timestamp(0, 0);
                          final bd = bv is Timestamp ? bv : Timestamp(0, 0);
                          return bd.compareTo(ad);
                        });

                      if (docs.isEmpty) {
                        return const Center(
                          child: Text(
                            'No advertisements yet. Click Add Advertisement to create one.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF52677C)),
                          ),
                        );
                      }

                      return ListView.separated(
                        itemCount: docs.length,
                        padding: EdgeInsets.only(bottom: isMobile ? 12 : 20),
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final data = doc.data();
                          final active = data['active'] == true;
                          final imageBase64 =
                          (data['imageBase64'] ?? '').toString();
                          final title =
                          (data['title'] ?? 'Untitled').toString();
                          final description =
                          (data['description'] ?? '').toString();
                          final bookId = (data['bookId'] ?? '').toString();

                          final image = ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: SizedBox(
                              width: isMobile ? 84 : 100,
                              height: isMobile ? 64 : 65,
                              child: imageBase64.isEmpty
                                  ? const ColoredBox(
                                color: Color(0xFF173B54),
                                child: Icon(
                                  Icons.image,
                                  color: Colors.white,
                                ),
                              )
                                  : _base64Image(imageBase64,
                                  height: isMobile ? 64 : 65),
                            ),
                          );

                          final actions = Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              IconButton(
                                tooltip: 'Edit',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _edit(doc.id, data),
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  color: Colors.cyanAccent,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Delete',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _delete(doc.id),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ],
                          );

                          if (isMobile) {
                            return Card(
                              margin: EdgeInsets.zero,
                              color: const Color(0xFF102B43),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Row(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: <Widget>[
                                        image,
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            title,
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (description.isNotEmpty) ...<Widget>[
                                      const SizedBox(height: 8),
                                      Text(
                                        description,
                                        style: const TextStyle(
                                            color: Color(0xFFD5E5EA)),
                                      ),
                                    ],
                                    const SizedBox(height: 8),
                                    Text(
                                      '${active ? 'ACTIVE' : 'HIDDEN'} • Book ID: $bookId',
                                      style: TextStyle(
                                        color: active
                                            ? Colors.greenAccent
                                            : Color(0xFF7A8EA0),
                                        fontSize: 12,
                                      ),
                                    ),
                                    const Divider(color: Colors.white12),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: actions,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }

                          return Card(
                            margin: EdgeInsets.zero,
                            color: const Color(0xFF102B43),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(12),
                              leading: image,
                              title: Text(
                                title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '$description\n'
                                    '${active ? 'ACTIVE' : 'HIDDEN'} • Book ID: $bookId',
                                style: TextStyle(
                                  color: active
                                      ? Colors.greenAccent
                                      : Color(0xFF7A8EA0),
                                ),
                              ),
                              isThreeLine: true,
                              trailing: actions,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
