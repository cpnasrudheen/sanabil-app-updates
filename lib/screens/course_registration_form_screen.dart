import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class CourseRegistrationFormScreen extends StatefulWidget {
  const CourseRegistrationFormScreen({super.key, required this.courseId, required this.courseTitle});

  final String courseId;
  final String courseTitle;

  @override
  State<CourseRegistrationFormScreen> createState() => _CourseRegistrationFormScreenState();
}

class _CourseRegistrationFormScreenState extends State<CourseRegistrationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _englishName = TextEditingController();
  final _arabicName = TextEditingController();
  final _dob = TextEditingController();
  final _fatherName = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _place = TextEditingController();
  final _idType = TextEditingController();
  final _feeMethod = TextEditingController();
  XFile? _photo;
  XFile? _identity;
  XFile? _receipt;
  bool _confirmed = false;
  bool _submitting = false;

  @override
  void dispose() {
    for (final controller in [_englishName, _arabicName, _dob, _fatherName, _address, _phone, _whatsapp, _place, _idType, _feeMethod]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<XFile?> _chooseImage() => ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);

  Future<XFile?> _chooseDocument() async {
    final file = await openFile(acceptedTypeGroups: [
      const XTypeGroup(label: 'Image or PDF', extensions: ['jpg', 'jpeg', 'png', 'pdf'])
    ]);
    if (file == null) return null;
    return file;
  }

  Future<String> _upload(XFile file, String kind) async {
    final Uint8List bytes = await file.readAsBytes();
    final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path = 'course_registrations/${widget.courseId}/${DateTime.now().microsecondsSinceEpoch}_${kind}_$safeName';
    final ref = FirebaseStorage.instance.ref(path);
    final metadata = SettableMetadata(contentType: file.mimeType);
    await ref.putData(bytes, metadata);
    return ref.getDownloadURL();
  }

  String? _required(String? value) => (value == null || value.trim().isEmpty) ? 'ഈ വിവരങ്ങൾ നൽകണം' : null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_confirmed) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('വിവരങ്ങൾ ശരിയാണെന്ന് ഉറപ്പാക്കുക.')));
      return;
    }
    if (_photo == null || _identity == null || _receipt == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ഫോട്ടോ, തിരിച്ചറിയൽ രേഖ, ഫീസ് സ്ലിപ്പ് എന്നിവ ചേർക്കുക.')));
      return;
    }
    setState(() => _submitting = true);
    try {
      final photoUrl = await _upload(_photo!, 'photo');
      final identityUrl = await _upload(_identity!, 'identity');
      final receiptUrl = await _upload(_receipt!, 'fee_receipt');
      final data = <String, dynamic>{
        'courseId': widget.courseId,
        'courseName': widget.courseTitle,
        'source': 'in_app',
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'pending',
        'paymentStatus': 'pending_review',
        'confirmation': true,
        'feePaymentMethod': _feeMethod.text.trim(),
        'feeReceiptUrl': receiptUrl,
        'nameEnglish': _englishName.text.trim(),
        'nameArabic': _arabicName.text.trim(),
        'photoUrl': photoUrl,
        'dateOfBirth': _dob.text.trim(),
        'identityDocumentType': _idType.text.trim(),
        'identityDocumentUrl': identityUrl,
        'fatherName': _fatherName.text.trim(),
        'fullAddress': _address.text.trim(),
        'phoneNumber': _phone.text.trim(),
        'whatsappNumber': _whatsapp.text.trim(),
        'placeCenter': _place.text.trim(),
      };
      await FirebaseFirestore.instance.collection('courseRegistrations').add(data);
      if (!mounted) return;
      showDialog<void>(context: context, barrierDismissible: false, builder: (context) => AlertDialog(
        title: const Text('Registration submitted'),
        content: const Text('നിങ്ങളുടെ അപേക്ഷ സ്വീകരിച്ചു. Admin പരിശോധിച്ച ശേഷം തുടർനടപടി അറിയിക്കും.'),
        actions: [TextButton(onPressed: () { Navigator.pop(context); Navigator.pop(context); }, child: const Text('OK'))],
      ));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('അപേക്ഷ അയയ്ക്കാൻ കഴിഞ്ഞില്ല: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5FAFC),
      appBar: AppBar(title: Text(widget.courseTitle), backgroundColor: const Color(0xFF0D2542), foregroundColor: Colors.white),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('courses').doc(widget.courseId).snapshots(),
        builder: (context, snapshot) {
          final course = snapshot.data?.data() ?? <String, dynamic>{};
          if (course['registrationOpen'] == false || course['enabled'] == false) {
            return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('ഈ കോഴ്സിന്റെ രജിസ്ട്രേഷൻ ഇപ്പോൾ അടച്ചിരിക്കുന്നു.')));
          }
          return Form(
            key: _formKey,
            child: ListView(padding: const EdgeInsets.all(16), children: [
              _heading('Student Registration'),
              _field(_englishName, 'Name in English (Block Letters)', required: true),
              _field(_arabicName, 'Name in Arabic'),
              _field(_dob, 'Date of Birth (YYYY-MM-DD)', required: true),
              _field(_fatherName, 'Name of Father', required: true),
              _field(_address, 'Full Address', required: true, maxLines: 3),
              _field(_phone, 'Phone Number', required: true, keyboard: TextInputType.phone),
              _field(_whatsapp, 'WhatsApp Number', required: true, keyboard: TextInputType.phone),
              _field(_place, widget.courseId == 'live_class' ? 'Place' : 'Place / Center', required: true),
              _field(_idType, 'Identity document type (Aadhaar / Passport / Birth Certificate)', required: true),
              _field(_feeMethod, 'Course fee payment method (GPay / Bank / Other)', required: true),
              const SizedBox(height: 10),
              _uploadTile('Upload Photo', _photo?.name, () async { final f = await _chooseImage(); if (f != null) setState(() => _photo = f); }),
              _uploadTile('Upload Identity Document', _identity?.name, () async { final f = await _chooseDocument(); if (f != null) setState(() => _identity = f); }),
              _uploadTile('Upload Course Fee Payment Slip', _receipt?.name, () async { final f = await _chooseDocument(); if (f != null) setState(() => _receipt = f); }),
              CheckboxListTile(value: _confirmed, onChanged: (v) => setState(() => _confirmed = v ?? false),
                  title: const Text('മുകളിൽ നൽകിയ വിവരങ്ങൾ ശരിയാണെന്ന് ഞാൻ ഉറപ്പുവരുത്തുന്നു.'), contentPadding: EdgeInsets.zero),
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: _submitting ? null : _submit,
                  icon: _submitting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send_rounded),
                  label: Text(_submitting ? 'Submitting...' : 'Submit Registration'),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0D2542), padding: const EdgeInsets.all(16))),
              const SizedBox(height: 20),
            ]),
          );
        },
      ),
    );
  }

  Widget _heading(String text) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(text, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0D2542))));

  Widget _field(TextEditingController controller, String label, {bool required = false, int maxLines = 1, TextInputType? keyboard}) => Padding(
      padding: const EdgeInsets.only(bottom: 12), child: TextFormField(controller: controller, maxLines: maxLines, keyboardType: keyboard,
      validator: required ? _required : null, decoration: InputDecoration(labelText: label, filled: true, fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFDCE9ED))))));

  Widget _uploadTile(String title, String? filename, VoidCallback onTap) => Card(
      child: ListTile(leading: const Icon(Icons.attach_file_rounded, color: Color(0xFF08AEBB)), title: Text(title),
          subtitle: Text(filename ?? 'Tap to choose file'), trailing: const Icon(Icons.upload_file_rounded), onTap: onTap));
}
