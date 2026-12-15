import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

class OtherActivitiesCustomerScreen extends StatelessWidget {
  const OtherActivitiesCustomerScreen({super.key});

  static const _navy = Color(0xFF0D2542);
  static const _cyan = Color(0xFF08AEBB);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5FAFC),
      appBar: AppBar(title: const Text('Other Activities'), backgroundColor: _navy, foregroundColor: Colors.white),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('other_activities').where('published', isEqualTo: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Activities could not be loaded. Please try again later.'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: _cyan));
          final docs = snapshot.data!.docs.toList();
          if (docs.isEmpty) return const Center(child: Text('No activities are available at the moment.'));
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final d = doc.data();
              final title = '${d['title'] ?? 'Activity'}';
              final poster = '${d['posterUrl'] ?? ''}'.trim();
              return Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => OtherActivityDetailsScreen(activityId: doc.id, data: d))),
                  child: Container(
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFD8EAF0))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (poster.isNotEmpty) ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(18)), child: Image.network(poster, width: double.infinity, height: 170, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(height: 30))),
                      Padding(padding: const EdgeInsets.all(16), child: Row(children: [
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title, style: const TextStyle(color: _navy, fontWeight: FontWeight.w900, fontSize: 17)),
                          if ('${d['subtitle'] ?? ''}'.trim().isNotEmpty) ...[
                            const SizedBox(height: 5), Text('${d['subtitle']}', style: const TextStyle(color: Color(0xFF607589))),
                          ],
                          if ('${d['dateText'] ?? ''}'.trim().isNotEmpty) ...[
                            const SizedBox(height: 7), Text('${d['dateText']}', style: const TextStyle(color: _cyan, fontWeight: FontWeight.w700, fontSize: 12)),
                          ],
                        ])),
                        const Icon(Icons.arrow_forward_rounded, color: _cyan),
                      ])),
                    ]),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class OtherActivityDetailsScreen extends StatelessWidget {
  const OtherActivityDetailsScreen({super.key, required this.activityId, required this.data});
  final String activityId;
  final Map<String, dynamic> data;
  static const _navy = Color(0xFF0D2542);
  static const _cyan = Color(0xFF08AEBB);

  @override
  Widget build(BuildContext context) {
    final categories = data['categories'] is List ? (data['categories'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : <Map<String, dynamic>>[];
    final poster = '${data['posterUrl'] ?? ''}'.trim();
    final payment = '${data['paymentInfo'] ?? ''}'.trim();
    final canRegister = data['registrationEnabled'] == true;
    return Scaffold(
      backgroundColor: const Color(0xFFF5FAFC),
      appBar: AppBar(title: const Text('Activity Details'), backgroundColor: _navy, foregroundColor: Colors.white),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        if (poster.isNotEmpty) ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.network(poster, fit: BoxFit.cover, width: double.infinity, errorBuilder: (_, __, ___) => const SizedBox.shrink())),
        const SizedBox(height: 16),
        Text('${data['title'] ?? 'Activity'}', style: const TextStyle(color: _navy, fontSize: 25, fontWeight: FontWeight.w900)),
        if ('${data['dateText'] ?? ''}'.trim().isNotEmpty) ...[
          const SizedBox(height: 8), Text('${data['dateText']}', style: const TextStyle(color: _cyan, fontWeight: FontWeight.w800)),
        ],
        const SizedBox(height: 18),
        Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFD8EAF0))), child: SelectableText('${data['description'] ?? ''}', style: const TextStyle(color: _navy, fontSize: 15, height: 1.55))),
        if (categories.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFD8EAF0))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Available Categories', style: TextStyle(color: _navy, fontWeight: FontWeight.w900, fontSize: 16)),
            const SizedBox(height: 10),
            ...categories.map(
                  (c) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${c['name'] ?? ''}',
                        style: const TextStyle(color: _navy),
                      ),
                    ),
                    Text(
                      '₹${c['price'] ?? 0}',
                      style: const TextStyle(
                        color: _cyan,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),          ])),
        ],
        if (payment.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFFEAF8FA), borderRadius: BorderRadius.circular(16)), child: SelectableText(payment, style: const TextStyle(color: _navy, fontWeight: FontWeight.w700, height: 1.5))),
        ],
        if (canRegister) ...[
          const SizedBox(height: 20),
          SizedBox(height: 52, child: FilledButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => OtherActivityRegistrationScreen(activityId: activityId, data: data))), icon: const Icon(Icons.app_registration_rounded), label: Text('${data['actionText'] ?? 'REGISTER'}'), style: FilledButton.styleFrom(backgroundColor: _cyan, foregroundColor: Colors.white)),),
        ],
        const SizedBox(height: 24),
      ]),
    );
  }
}


class OtherActivityRegistrationScreen extends StatefulWidget {
  const OtherActivityRegistrationScreen({super.key, required this.activityId, required this.data});
  final String activityId;
  final Map<String, dynamic> data;

  @override
  State<OtherActivityRegistrationScreen> createState() => _OtherActivityRegistrationScreenState();
}

class _OtherActivityRegistrationScreenState extends State<OtherActivityRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  final _address = TextEditingController();
  final _picker = ImagePicker();

  String? _category;
  XFile? _paymentScreenshot;
  Uint8List? _paymentScreenshotBytes;
  bool _paymentCompleted = false;
  bool _saving = false;

  static const _navy = Color(0xFF0D2542);
  static const _cyan = Color(0xFF08AEBB);
  static const _upiId = 'markaz1@fbl';
  static const _qrAsset = 'assets/images/payment_qr.jpg';

  List<Map<String, dynamic>> get _categories =>
      widget.data['categories'] is List
          ? (widget.data['categories'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList()
          : <Map<String, dynamic>>[];

  Map<String, dynamic>? get _selectedCategory {
    for (final category in _categories) {
      if ('${category['name']}' == _category) return category;
    }
    return null;
  }

  double get _amount {
    final value = _selectedCategory?['price'];
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _payWithUpi() async {
    if (_category == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a category / kit first.')),
      );
      return;
    }
    final uri = Uri.parse(
      'upi://pay?pa=$_upiId&pn=Markaz%20Sanabilul%20Uloom&am=${_amount.toStringAsFixed(2)}&cu=INR',
    );
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No UPI app found. Please scan the QR code to pay.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to open UPI app. Please scan the QR code.')),
        );
      }
    }
  }

  Future<void> _pickPaymentScreenshot() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 65,
        maxWidth: 1400,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > 700 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Image is too large. Please choose a smaller screenshot (under 700 KB).')),
          );
        }
        return;
      }
      setState(() {
        _paymentScreenshot = picked;
        _paymentScreenshotBytes = bytes;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not select screenshot: $e')),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categories.isNotEmpty && _category == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category / kit.')),
      );
      return;
    }
    if (!_paymentCompleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please confirm that you have completed the payment.')),
      );
      return;
    }
    if (_paymentScreenshotBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please attach the payment screenshot.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final firestore = FirebaseFirestore.instance;
      final registrations = firestore.collection('other_activity_registrations');
      final ref = registrations.doc();
      final counterRef = firestore
          .collection('registration_counters')
          .doc('other_activity_registrations');

      // Transaction keeps registration numbers unique if users register simultaneously.
      final registrationNumber = await firestore.runTransaction<String>((transaction) async {
        final counterSnapshot = await transaction.get(counterRef);
        final lastNumber = (counterSnapshot.data()?['lastNumber'] as num?)?.toInt() ?? 100;
        final nextNumber = lastNumber + 1;
        final formattedNumber = 'SBRC${nextNumber.toString().padLeft(5, '0')}';

        transaction.set(counterRef, {'lastNumber': nextNumber}, SetOptions(merge: true));
        transaction.set(ref, {
          'registrationId': ref.id,
          'registrationNumber': formattedNumber,
          'activityId': widget.activityId,
          'activityTitle': '${widget.data['title'] ?? ''}',
          'participantName': _name.text.trim(),
          'mobile': _mobile.text.trim(),
          'address': _address.text.trim(),
          'category': _category ?? '',
          'kitPrice': _amount,
          'paymentScreenshotBase64': base64Encode(_paymentScreenshotBytes!),
          'paymentScreenshotFileName': _paymentScreenshot?.name ?? 'payment_screenshot',
          'paymentCompleted': _paymentCompleted,
          'paymentStatus': 'verification_pending',
          'createdAt': FieldValue.serverTimestamp(),
        });
        return formattedNumber;
      });

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Registration Successful!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Directionality(
                textDirection: TextDirection.rtl,
                child: Text(
                  'جَزَاكَ اللَّهُ خَيْرًا',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _navy),
                ),
              ),
              const SizedBox(height: 18),
              const Text('Your Registration Number:', textAlign: TextAlign.center),
              const SizedBox(height: 8),
              SelectableText(
                registrationNumber,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: _cyan),
              ),
              const SizedBox(height: 14),
              const Text(
                'Please save your Registration Number for future reference.\\n\\nനിങ്ങളുടെ Registration Number നിർബന്ധമായും സൂക്ഷിച്ചുവെക്കുക.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Registration failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _textField(
      TextEditingController controller,
      String label, {
        int lines = 1,
        TextInputType? keyboardType,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: lines,
        keyboardType: keyboardType,
        validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter $label' : null,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: const Color(0xFFF5FAFC),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _paymentSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF8FA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD8EAF0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('PAYMENT', style: TextStyle(color: _navy, fontWeight: FontWeight.w900, fontSize: 17)),
          const SizedBox(height: 12),
          Text('Total Payable: ₹${_amount.toStringAsFixed(2)}',
              style: const TextStyle(color: _navy, fontWeight: FontWeight.w900, fontSize: 18)),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _payWithUpi,
            icon: const Icon(Icons.account_balance_wallet_rounded),
            label: const Text('PAY WITH UPI'),
            style: FilledButton.styleFrom(backgroundColor: _cyan, foregroundColor: Colors.white),
          ),
          const SizedBox(height: 14),
          const Text('Scan QR & Pay', textAlign: TextAlign.center,
              style: TextStyle(color: _navy, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Center(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Image.asset(
                _qrAsset,
                width: 190,
                height: 190,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox(
                  width: 190,
                  height: 190,
                  child: Center(child: Text('QR image not found')),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const SelectableText(_upiId, textAlign: TextAlign.center,
              style: TextStyle(color: _navy, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _pickPaymentScreenshot,
            icon: const Icon(Icons.upload_file_rounded),
            label: Text(_paymentScreenshot == null ? 'UPLOAD PAYMENT SCREENSHOT' : 'CHANGE PAYMENT SCREENSHOT'),
          ),
          if (_paymentScreenshotBytes != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(_paymentScreenshotBytes!, height: 180, fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Text('Screenshot selected')),
            ),
            const SizedBox(height: 5),
            Text(_paymentScreenshot?.name ?? 'Screenshot selected',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF607589), fontSize: 12)),
          ],
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _paymentCompleted,
            onChanged: (value) => setState(() => _paymentCompleted = value ?? false),
            title: const Text('I have completed the payment',
                style: TextStyle(color: _navy, fontWeight: FontWeight.w700)),
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: _cyan,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5FAFC),
      appBar: AppBar(
        title: const Text('Activity Registration'),
        backgroundColor: _navy,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('${widget.data['title'] ?? 'Activity'}',
                          style: const TextStyle(color: _navy, fontWeight: FontWeight.w900, fontSize: 20)),
                      const SizedBox(height: 18),
                      _textField(_name, 'Participant name'),
                      _textField(_mobile, 'Mobile / WhatsApp number', keyboardType: TextInputType.phone),
                      if (_categories.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: DropdownButtonFormField<String>(
                            value: _category,
                            decoration: InputDecoration(
                              labelText: 'Choose category / kit',
                              filled: true,
                              fillColor: const Color(0xFFF5FAFC),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            items: _categories.map((c) => DropdownMenuItem<String>(
                              value: '${c['name']}',
                              child: Text('${c['name']} — ₹${c['price']}'),
                            )).toList(),
                            onChanged: (v) => setState(() => _category = v),
                            validator: (v) => v == null ? 'Please select a category' : null,
                          ),
                        ),
                      _textField(_address, 'Full address', lines: 3),
                      const SizedBox(height: 8),
                      _paymentSection(),
                      const SizedBox(height: 18),
                      SizedBox(
                        height: 50,
                        child: FilledButton(
                          onPressed: _saving ? null : _submit,
                          style: FilledButton.styleFrom(backgroundColor: _cyan, foregroundColor: Colors.white),
                          child: _saving
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text('SUBMIT REGISTRATION'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// ADMIN: Create/edit/publish activities and review customer registrations.
// Keep OtherActivitiesCustomerScreen for the customer-facing activity list.
// -----------------------------------------------------------------------------

class OtherActivitiesAdminScreen extends StatelessWidget {
  const OtherActivitiesAdminScreen({super.key});

  static const _navy = Color(0xFF0D2542);
  static const _cyan = Color(0xFF08AEBB);
  static const _background = Color(0xFFF5FAFC);
  static const _border = Color(0xFFD8EAF0);
  static const _muted = Color(0xFF607589);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _cyan,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Activity', style: TextStyle(fontWeight: FontWeight.w800)),
        onPressed: () => _openEditor(context),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 700;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(compact ? 12 : 22, compact ? 12 : 20, compact ? 12 : 22, 100),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1250),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 24, vertical: compact ? 16 : 22),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: _border),
                          boxShadow: const [BoxShadow(color: Color(0x0A0D2542), blurRadius: 18, offset: Offset(0, 6))],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: compact ? 46 : 54,
                              height: compact ? 46 : 54,
                              decoration: BoxDecoration(color: _cyan.withOpacity(.12), borderRadius: BorderRadius.circular(15)),
                              child: const Icon(Icons.event_note_rounded, color: _cyan, size: 28),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('Other Activities', style: TextStyle(color: _navy, fontSize: compact ? 20 : 25, fontWeight: FontWeight.w900)),
                                const SizedBox(height: 4),
                                const Text('Manage activities, registrations and publication', style: TextStyle(color: _muted, fontSize: 13)),
                              ]),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: FirebaseFirestore.instance.collection('other_activities').orderBy('createdAt', descending: true).snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.hasError) return _adminStateCard(Icons.error_outline_rounded, 'Could not load activities', 'Please check your connection and try again.');
                          if (!snapshot.hasData) return const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: _cyan)));
                          final docs = snapshot.data!.docs;
                          if (docs.isEmpty) return _adminStateCard(Icons.event_busy_rounded, 'No activities yet', 'Tap “Add Activity” to create your first activity.');
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                                child: Row(children: [
                                  const Text('ACTIVITY LIST', style: TextStyle(color: _navy, fontWeight: FontWeight.w900, letterSpacing: 1.1, fontSize: 12)),
                                  const Spacer(),
                                  Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: _cyan.withOpacity(.10), borderRadius: BorderRadius.circular(20)), child: Text('${docs.length} activities', style: const TextStyle(color: _cyan, fontWeight: FontWeight.w800, fontSize: 12))),
                                ]),
                              ),
                              ...docs.map((doc) {
                                final data = doc.data();
                                final published = data['published'] == true;
                                final title = '${data['title'] ?? 'Untitled Activity'}';
                                final dateText = '${data['dateText'] ?? ''}'.trim();
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _border), boxShadow: const [BoxShadow(color: Color(0x080D2542), blurRadius: 12, offset: Offset(0, 4))]),
                                  child: Material(
                                    color: Colors.transparent,
                                    borderRadius: BorderRadius.circular(18),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(18),
                                      onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => OtherActivityAdminRegistrationsScreen(activityId: doc.id, activityTitle: title))),
                                      child: Padding(
                                        padding: EdgeInsets.all(compact ? 16 : 22),
                                        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                                          Container(width: 50, height: 50, decoration: BoxDecoration(color: published ? _cyan.withOpacity(.12) : const Color(0xFFF0F3F6), borderRadius: BorderRadius.circular(14)), child: Icon(published ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: published ? _cyan : _muted)),
                                          const SizedBox(width: 14),
                                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                            Text(title, style: const TextStyle(color: _navy, fontSize: 15, fontWeight: FontWeight.w900)),
                                            if (dateText.isNotEmpty) ...[const SizedBox(height: 5), Text(dateText, style: const TextStyle(color: _muted, fontSize: 12))],
                                            const SizedBox(height: 8),
                                            Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: published ? const Color(0xFFE8F7F4) : const Color(0xFFF1F3F5), borderRadius: BorderRadius.circular(20)), child: Text(published ? 'PUBLISHED' : 'DRAFT / HIDDEN', style: TextStyle(color: published ? const Color(0xFF17866F) : _muted, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .5))),
                                          ])),
                                          PopupMenuButton<String>(
                                            tooltip: 'Activity options',
                                            icon: const Icon(Icons.more_vert_rounded, color: _muted),
                                            onSelected: (value) async {
                                              if (value == 'edit') {
                                                await _openEditor(context, docId: doc.id, data: data);
                                              } else if (value == 'registrations') {
                                                await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => OtherActivityAdminRegistrationsScreen(activityId: doc.id, activityTitle: title)));
                                              } else if (value == 'publish') {
                                                await doc.reference.update({'published': !published});
                                              } else if (value == 'delete') {
                                                final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
                                                  title: const Text('Delete activity?'),
                                                  content: const Text('This removes the activity. Existing registrations will remain.'),
                                                  actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete'))],
                                                ));
                                                if (confirm == true) await doc.reference.delete();
                                              }
                                            },
                                            itemBuilder: (_) => [
                                              const PopupMenuItem(value: 'edit', child: Text('Edit activity')),
                                              const PopupMenuItem(value: 'registrations', child: Text('View registrations')),
                                              PopupMenuItem(value: 'publish', child: Text(published ? 'Unpublish' : 'Publish')),
                                              const PopupMenuItem(value: 'delete', child: Text('Delete activity')),
                                            ],
                                          ),
                                        ]),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _adminStateCard(IconData icon, String title, String message) {
    return Container(width: double.infinity, padding: const EdgeInsets.all(28), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _border)), child: Column(children: [Icon(icon, color: _cyan, size: 36), const SizedBox(height: 12), Text(title, style: const TextStyle(color: _navy, fontWeight: FontWeight.w900, fontSize: 17)), const SizedBox(height: 6), Text(message, textAlign: TextAlign.center, style: const TextStyle(color: _muted))]));
  }

  Future<void> _openEditor(BuildContext context,
      {String? docId, Map<String, dynamic>? data}) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => OtherActivityAdminEditorDialog(docId: docId, initialData: data),
    );
  }
}

class OtherActivityAdminEditorDialog extends StatefulWidget {
  const OtherActivityAdminEditorDialog({super.key, this.docId, this.initialData});
  final String? docId;
  final Map<String, dynamic>? initialData;

  @override
  State<OtherActivityAdminEditorDialog> createState() =>
      _OtherActivityAdminEditorDialogState();
}

class _OtherActivityAdminEditorDialogState extends State<OtherActivityAdminEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _subtitle;
  late final TextEditingController _date;
  late final TextEditingController _description;
  late final TextEditingController _poster;
  late final TextEditingController _payment;
  late final TextEditingController _actionText;
  late final TextEditingController _categories;
  bool _enabled = true;
  bool _published = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final d = widget.initialData ?? {};
    _title = TextEditingController(text: '${d['title'] ?? ''}');
    _subtitle = TextEditingController(text: '${d['subtitle'] ?? ''}');
    _date = TextEditingController(text: '${d['dateText'] ?? ''}');
    _description = TextEditingController(text: '${d['description'] ?? ''}');
    _poster = TextEditingController(text: '${d['posterUrl'] ?? ''}');
    _payment = TextEditingController(text: '${d['paymentInfo'] ?? ''}');
    _actionText = TextEditingController(text: '${d['actionText'] ?? 'REGISTER'}');
    final cats = d['categories'] is List ? (d['categories'] as List) : [];
    _categories = TextEditingController(
      text: cats.whereType<Map>().map((c) => '${c['name'] ?? ''} | ${c['price'] ?? 0}').join('\n'),
    );
    _enabled = d['registrationEnabled'] != false;
    _published = d['published'] == true;
  }

  @override
  void dispose() {
    for (final c in [_title, _subtitle, _date, _description, _poster, _payment, _actionText, _categories]) {
      c.dispose();
    }
    super.dispose();
  }

  List<Map<String, dynamic>> _parseCategories() {
    final result = <Map<String, dynamic>>[];
    for (final line in _categories.text.split('\n')) {
      if (line.trim().isEmpty) continue;
      final parts = line.split('|');
      if (parts.length < 2) throw const FormatException('Use one category per line: Name | Price');
      final name = parts.first.trim();
      final price = double.tryParse(parts.sublist(1).join('|').trim());
      if (name.isEmpty || price == null || price < 0) {
        throw const FormatException('Check category names and prices.');
      }
      result.add({'name': name, 'price': price});
    }
    return result;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    List<Map<String, dynamic>> categories;
    try {
      categories = _parseCategories();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      return;
    }
    setState(() => _saving = true);
    try {
      final ref = widget.docId == null
          ? FirebaseFirestore.instance.collection('other_activities').doc()
          : FirebaseFirestore.instance.collection('other_activities').doc(widget.docId);
      final payload = <String, dynamic>{
        'title': _title.text.trim(),
        'subtitle': _subtitle.text.trim(),
        'dateText': _date.text.trim(),
        'description': _description.text.trim(),
        'posterUrl': _poster.text.trim(),
        'paymentInfo': _payment.text.trim(),
        'actionText': _actionText.text.trim().isEmpty ? 'REGISTER' : _actionText.text.trim(),
        'categories': categories,
        'registrationEnabled': _enabled,
        'published': _published,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (widget.docId == null) payload['createdAt'] = FieldValue.serverTimestamp();
      await ref.set(payload, SetOptions(merge: true));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(TextEditingController c, String label, {int lines = 1, bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        maxLines: lines,
        validator: required ? (v) => v == null || v.trim().isEmpty ? 'Required' : null : null,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.docId == null ? 'Add New Activity' : 'Edit Activity'),
      content: SizedBox(
        width: 560,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _field(_title, 'Activity title', required: true),
              _field(_subtitle, 'Subtitle'),
              _field(_date, 'Date / schedule text'),
              _field(_description, 'Description', lines: 4),
              _field(_poster, 'Poster image URL'),
              _field(_categories, 'Categories — one per line: Category name | Price', lines: 4),
              _field(_payment, 'Payment instructions / information', lines: 3),
              _field(_actionText, 'Registration button text'),
              SwitchListTile(
                title: const Text('Enable customer registration'),
                value: _enabled,
                onChanged: (v) => setState(() => _enabled = v),
              ),
              SwitchListTile(
                title: const Text('Publish activity (visible to customers)'),
                value: _published,
                onChanged: (v) => setState(() => _published = v),
              ),
            ]),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator()) : const Text('Save Activity'),
        ),
      ],
    );
  }
}

String _formatRegistrationDateTime(dynamic value) {
  DateTime? dateTime;
  if (value is Timestamp) {
    dateTime = value.toDate().toLocal();
  } else if (value is DateTime) {
    dateTime = value.toLocal();
  }
  if (dateTime == null) return 'Not available (older registration)';
  final day = dateTime.day.toString().padLeft(2, '0');
  final month = dateTime.month.toString().padLeft(2, '0');
  final year = dateTime.year.toString();
  final hour24 = dateTime.hour;
  final hour = (hour24 % 12 == 0) ? 12 : hour24 % 12;
  final minute = dateTime.minute.toString().padLeft(2, '0');
  final period = hour24 >= 12 ? 'PM' : 'AM';
  return '$day/$month/$year  $hour:$minute $period';
}

class OtherActivityAdminRegistrationsScreen extends StatelessWidget {
  const OtherActivityAdminRegistrationsScreen({
    super.key, required this.activityId, required this.activityTitle,
  });
  final String activityId;
  final String activityTitle;

  static const _navy = Color(0xFF0D2542);
  static const _cyan = Color(0xFF08AEBB);

  Future<void> _editRegistration(
      BuildContext context,
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) async {
    final data = doc.data();
    final name = TextEditingController(text: '${data['participantName'] ?? ''}');
    final mobile = TextEditingController(text: '${data['mobile'] ?? ''}');
    final address = TextEditingController(text: '${data['address'] ?? ''}');
    final category = TextEditingController(text: '${data['category'] ?? ''}');
    final price = TextEditingController(text: '${data['kitPrice'] ?? 0}');

    final formKey = GlobalKey<FormState>();
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Registration'),
        content: SizedBox(
          width: 520,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Participant name'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  TextFormField(
                    controller: mobile,
                    decoration: const InputDecoration(labelText: 'Mobile / WhatsApp'),
                    keyboardType: TextInputType.phone,
                    validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  TextFormField(
                    controller: category,
                    decoration: const InputDecoration(labelText: 'Category / Kit'),
                  ),
                  TextFormField(
                    controller: price,
                    decoration: const InputDecoration(labelText: 'Amount (₹)'),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) {
                      final amount = double.tryParse((v ?? '').trim());
                      return amount == null || amount < 0 ? 'Enter a valid amount' : null;
                    },
                  ),
                  TextFormField(
                    controller: address,
                    decoration: const InputDecoration(labelText: 'Address'),
                    maxLines: 3,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx, {
                'participantName': name.text.trim(),
                'mobile': mobile.text.trim(),
                'address': address.text.trim(),
                'category': category.text.trim(),
                'kitPrice': double.parse(price.text.trim()),
                'updatedAt': FieldValue.serverTimestamp(),
              });
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );

    name.dispose();
    mobile.dispose();
    address.dispose();
    category.dispose();
    price.dispose();

    if (result == null) return;
    try {
      await doc.reference.update(result);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registration updated successfully.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update failed: $e')),
        );
      }
    }
  }

  Future<void> _deleteRegistration(
      BuildContext context,
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) async {
    final name = '${doc.data()['participantName'] ?? 'this participant'}';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Registration?'),
        content: Text('Are you sure you want to delete the registration of $name? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await doc.reference.delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registration deleted.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5FAFC),
      appBar: AppBar(
        title: Text('Registrations — $activityTitle'),
        backgroundColor: _navy,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('other_activity_registrations')
            .where('activityId', isEqualTo: activityId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Could not load registrations.'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs.toList()
            ..sort((a, b) {
              final av = a.data()['createdAt'];
              final bv = b.data()['createdAt'];
              final ad = av is Timestamp ? av : Timestamp(0, 0);
              final bd = bv is Timestamp ? bv : Timestamp(0, 0);
              return bd.compareTo(ad);
            });
          if (docs.isEmpty) return const Center(child: Text('No registrations yet.'));
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final doc = docs[i];
              final d = doc.data();
              final status = '${d['paymentStatus'] ?? 'verification_pending'}';
              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  title: Text('${d['participantName'] ?? 'Participant'}',
                      style: const TextStyle(color: _navy, fontWeight: FontWeight.w800, fontSize: 16)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Registration: ${d['registrationNumber'] ?? ''}\\n'
                          'Registered: ${_formatRegistrationDateTime(d['createdAt'])}\\n'
                          'Mobile: ${d['mobile'] ?? ''}\\n'
                          'Category: ${d['category'] ?? ''} — ₹${d['kitPrice'] ?? 0}\\n'
                          'Payment: $status',
                      style: const TextStyle(height: 1.5),
                    ),
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    tooltip: 'Registration options',
                    onSelected: (value) {
                      if (value == 'view') {
                        Navigator.push(context, MaterialPageRoute<void>(
                          builder: (_) => OtherActivityRegistrationAdminDetailsScreen(
                            registrationId: doc.id, data: d,
                          ),
                        ));
                      } else if (value == 'edit') {
                        _editRegistration(context, doc);
                      } else if (value == 'delete') {
                        _deleteRegistration(context, doc);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'view', child: Text('View details')),
                      PopupMenuItem(value: 'edit', child: Text('Edit registration')),
                      PopupMenuItem(value: 'delete', child: Text('Delete registration')),
                    ],
                  ),
                  onTap: () => Navigator.push(context, MaterialPageRoute<void>(
                    builder: (_) => OtherActivityRegistrationAdminDetailsScreen(
                      registrationId: doc.id, data: d,
                    ),
                  )),
                ),
              );
            },
          );
        },
      ),
    );
  }
}


class OtherActivityRegistrationAdminDetailsScreen extends StatelessWidget {
  const OtherActivityRegistrationAdminDetailsScreen({
    super.key, required this.registrationId, required this.data,
  });
  final String registrationId;
  final Map<String, dynamic> data;

  Future<void> _setStatus(BuildContext context, String status) async {
    await FirebaseFirestore.instance.collection('other_activity_registrations')
        .doc(registrationId).update({'paymentStatus': status, 'reviewedAt': FieldValue.serverTimestamp()});
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Payment status updated: $status')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final encoded = '${data['paymentScreenshotBase64'] ?? ''}';
    Uint8List? imageBytes;
    try {
      if (encoded.isNotEmpty) imageBytes = base64Decode(encoded);
    } catch (_) {}
    Widget detail(String label, dynamic value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SelectableText('$label: ${value ?? ''}'),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Registration Details'),
          backgroundColor: const Color(0xFF0D2542), foregroundColor: Colors.white),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            detail('Registration No.', data['registrationNumber']),
            detail('Registration date & time', _formatRegistrationDateTime(data['createdAt'])),
            detail('Activity', data['activityTitle']),
            detail('Name', data['participantName']),
            detail('Mobile / WhatsApp', data['mobile']),
            detail('Category / Kit', data['category']),
            detail('Amount', '₹${data['kitPrice'] ?? 0}'),
            detail('Address', data['address']),
            detail('Payment status', data['paymentStatus'] ?? 'verification_pending'),
            detail('Payment completed checkbox', data['paymentCompleted']),
          ],
        ))),
        const SizedBox(height: 12),
        if (imageBytes != null) Card(
          child: Padding(padding: const EdgeInsets.all(12), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Payment Screenshot', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Image.memory(imageBytes, fit: BoxFit.contain),
            ],
          )),
        ),
        const SizedBox(height: 12),
        const Text('Review payment', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton(onPressed: () => _setStatus(context, 'verified'), child: const Text('Mark Verified')),
          OutlinedButton(onPressed: () => _setStatus(context, 'rejected'), child: const Text('Reject Payment')),
          TextButton(onPressed: () => _setStatus(context, 'verification_pending'), child: const Text('Set Pending')),
        ]),
      ]),
    );
  }
}

