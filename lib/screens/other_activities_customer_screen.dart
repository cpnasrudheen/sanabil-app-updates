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
      final ref = firestore.collection('other_activity_registrations').doc();
      final counterRef = firestore
          .collection('registration_counters')
          .doc('other_activity_registrations');

      // Transaction allocates a unique sequential registration number.
      final registrationNumber = await firestore.runTransaction<String>((transaction) async {
        final counterSnapshot = await transaction.get(counterRef);
        final lastNumber =
            (counterSnapshot.data()?['lastNumber'] as num?)?.toInt() ?? 100;
        final nextNumber = lastNumber + 1;
        final formattedNumber = 'SBRC${nextNumber.toString().padLeft(5, '0')}';

        transaction.set(
          counterRef,
          {'lastNumber': nextNumber},
          SetOptions(merge: true),
        );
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
          'paymentScreenshotFileName':
          _paymentScreenshot?.name ?? 'payment_screenshot',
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
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Your Registration Number:', textAlign: TextAlign.center),
              const SizedBox(height: 8),
              SelectableText(
                registrationNumber,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 14),
              const Text(
                'Please save your Registration Number for future reference.\n\n'
                    'നിങ്ങളുടെ Registration Number നിർബന്ധമായും സൂക്ഷിച്ചുവെക്കുക.',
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
