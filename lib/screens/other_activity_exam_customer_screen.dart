import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class OtherActivityExamCustomerScreen extends StatefulWidget {
  const OtherActivityExamCustomerScreen({super.key, required this.activityId, required this.activityTitle});
  final String activityId;
  final String activityTitle;
  @override
  State<OtherActivityExamCustomerScreen> createState() => _OtherActivityExamCustomerScreenState();
}

class _OtherActivityExamCustomerScreenState extends State<OtherActivityExamCustomerScreen> {
  static const navy = Color(0xFF0D2542), cyan = Color(0xFF08AEBB);
  final _login = TextEditingController();
  bool _busy = false;
  String? _error;
  Map<String,dynamic>? _registration;
  String? _registrationDocId;
  String? _phoneAttemptDocId;
  List<QueryDocumentSnapshot<Map<String,dynamic>>> _questions = [];
  Map<String,dynamic> _settings = {};
  final Map<String,dynamic> _answers = {};
  Timer? _timer;
  int _secondsLeft = 0;
  bool _started = false, _submitted = false;
  double _score = 0;

  CollectionReference<Map<String,dynamic>> get _registrations => FirebaseFirestore.instance.collection('other_activity_registrations');
  CollectionReference<Map<String,dynamic>> get _questionsRef => FirebaseFirestore.instance.collection('other_activities').doc(widget.activityId).collection('exam_questions');
  DocumentReference<Map<String,dynamic>> get _settingsRef => FirebaseFirestore.instance.collection('other_activities').doc(widget.activityId).collection('exam').doc('settings');
  CollectionReference<Map<String,dynamic>> get _attempts => FirebaseFirestore.instance.collection('other_activities').doc(widget.activityId).collection('exam_attempts');

  @override
  void dispose() { _timer?.cancel(); _login.dispose(); super.dispose(); }

  String _normalisePhone(String value) =>
      value.replaceAll(RegExp(r'[^0-9]'), '');

  Future<void> _verifyAndStart() async {
    final value = _login.text.trim();
    if (value.isEmpty) {
      setState(() => _error =
      'Registration number or registered phone number enter ചെയ്യുക.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final settings = (await _settingsRef.get()).data() ?? {};
      if (settings['published'] != true) {
        throw Exception('Exam ഇപ്പോൾ Publish ചെയ്തിട്ടില്ല.');
      }

      QuerySnapshot<Map<String, dynamic>> result;
      final isRegistrationNumber = value.toUpperCase().startsWith('SBRC');

      if (isRegistrationNumber) {
        result = await _registrations
            .where('activityId', isEqualTo: widget.activityId)
            .where('registrationNumber', isEqualTo: value.toUpperCase())
            .limit(2)
            .get();
      } else {
        result = await _registrations
            .where('activityId', isEqualTo: widget.activityId)
            .where('mobile', isEqualTo: value)
            .limit(20)
            .get();
      }

      if (result.docs.isEmpty) {
        throw Exception(
            'ഈ Activity-യിൽ ഈ വിവരങ്ങൾ ഉപയോഗിച്ച് Registration കണ്ടെത്തിയില്ല.');
      }

      QueryDocumentSnapshot<Map<String, dynamic>> registration;
      if (result.docs.length > 1) {
        if (!mounted) return;
        final selected =
        await showDialog<QueryDocumentSnapshot<Map<String, dynamic>>>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Select Registration'),
            content: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: result.docs
                    .map(
                      (doc) => ListTile(
                    title: Text(
                        '${doc.data()['participantName'] ?? 'Participant'}'),
                    subtitle: Text(
                        '${doc.data()['registrationNumber'] ?? ''}'),
                    onTap: () => Navigator.pop(ctx, doc),
                  ),
                )
                    .toList(),
              ),
            ),
          ),
        );
        if (selected == null) return;
        registration = selected;
      } else {
        registration = result.docs.first;
      }

      final questionsSnap = await _questionsRef.orderBy('createdAt').get();
      if (questionsSnap.docs.isEmpty) {
        throw Exception('Exam Questions ലഭ്യമല്ല.');
      }

      final phone = _normalisePhone('${registration.data()['mobile'] ?? ''}');
      if (phone.isEmpty) {
        throw Exception(
            'ഈ Registration-ൽ സാധുവായ Phone Number ലഭ്യമല്ല. Admin-നെ ബന്ധപ്പെടുക.');
      }

      final attemptRef = _attempts.doc(registration.id);
      // A second unique record prevents the same phone from starting the
      // same exam through another registration number.
      final phoneAttemptId = 'phone_${Uri.encodeComponent(phone)}';
      final phoneAttemptRef = _attempts.doc(phoneAttemptId);

      await FirebaseFirestore.instance.runTransaction((tx) async {
        final existingRegistrationAttempt = await tx.get(attemptRef);
        final existingPhoneAttempt = await tx.get(phoneAttemptRef);

        if (existingRegistrationAttempt.exists) {
          throw Exception(
              'ഈ Registration Number ഉപയോഗിച്ച് ഈ Exam ഇതിനകം എഴുതിയിട്ടുണ്ട്. വീണ്ടും എഴുതാൻ കഴിയില്ല.');
        }

        if (existingPhoneAttempt.exists) {
          throw Exception(
              'ഈ Phone Number ഉപയോഗിച്ച് ഈ Exam ഇതിനകം എഴുതിയിട്ടുണ്ട്. വീണ്ടും പരീക്ഷ എഴുതാൻ കഴിയില്ല.');
        }

        final attemptData = <String, dynamic>{
          'registrationId': registration.id,
          'registrationNumber': registration.data()['registrationNumber'],
          'participantName': registration.data()['participantName'],
          'mobile': registration.data()['mobile'],
          'status': 'started',
          'startedAt': FieldValue.serverTimestamp(),
          'submittedAt': null,
          'answers': <String, dynamic>{},
          'obtainedMarks': 0,
        };

        tx.set(attemptRef, attemptData);
        tx.set(phoneAttemptRef, {
          ...attemptData,
          'isPhoneAttemptLock': true,
          'linkedRegistrationAttemptId': registration.id,
        });
      });

      if (!mounted) return;
      setState(() {
        _registration = registration.data();
        _registrationDocId = registration.id;
        _phoneAttemptDocId = phoneAttemptId;
        _settings = settings;
        _questions = questionsSnap.docs;
        _started = true;
        _secondsLeft =
            ((settings['durationMinutes'] as num?)?.toInt() ?? 30) * 60;
      });

      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted || _submitted) {
          t.cancel();
          return;
        }
        if (_secondsLeft <= 1) {
          setState(() => _secondsLeft = 0);
          t.cancel();
          _submit(auto: true);
        } else {
          setState(() => _secondsLeft--);
        }
      });
    } on FirebaseException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.code == 'permission-denied'
              ? 'Exam access അനുവദിച്ചിട്ടില്ല. ദയവായി Admin-നെ ബന്ധപ്പെടുക.'
              : 'പരിശോധന നടത്താൻ കഴിഞ്ഞില്ല. വീണ്ടും ശ്രമിക്കുക. (${e.code})';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() =>
        _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  double _calculateMarks() {
    double score = 0;
    for (final q in _questions) {
      final d = q.data(); final type = '${d['type'] ?? 'mcq'}'; final marks = (d['marks'] as num?)?.toDouble() ?? 1;
      if (type == 'mcq' || type == 'true_false') { if (_answers[q.id] == d['correctIndex']) score += marks; else if (_answers[q.id] != null) score -= ( _settings['negativeMarks'] as num?)?.toDouble() ?? 0; }
      else if (type == 'multiple_select') { final selected = (_answers[q.id] as List? ?? []).map((e) => (e as num).toInt()).toSet(); final correct = (d['correctIndexes'] as List? ?? []).map((e) => (e as num).toInt()).toSet(); if (selected.length == correct.length && selected.containsAll(correct)) score += marks; else if (selected.isNotEmpty) score -= (_settings['negativeMarks'] as num?)?.toDouble() ?? 0; }
      else if (type == 'short_answer') { final expected = '${d['correctAnswer'] ?? ''}'.trim().toLowerCase(); final actual = '${_answers[q.id] ?? ''}'.trim().toLowerCase(); if (expected.isNotEmpty && actual == expected) score += marks; }
    }
    return score < 0 ? 0 : score;
  }

  Future<void> _submit({bool auto = false}) async {
    if (_submitted || _registrationDocId == null) return;
    if (!auto) { final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Submit Exam?'), content: const Text('Submit your answers now? You cannot attempt this exam again.'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Continue Exam')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Submit'))])); if (ok != true) return; }
    _timer?.cancel(); final score = _calculateMarks();
    try {
      final submittedAt = FieldValue.serverTimestamp();
      final updateData = {
        'answers': _answers,
        'obtainedMarks': score,
        'status': 'submitted',
        'submittedAt': submittedAt,
        'autoSubmitted': auto,
      };
      final batch = FirebaseFirestore.instance.batch();
      batch.update(_attempts.doc(_registrationDocId), updateData);
      if (_phoneAttemptDocId != null) {
        batch.update(_attempts.doc(_phoneAttemptDocId), updateData);
      }
      await batch.commit();
      if (mounted) setState(() { _submitted = true; _score = score; });
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Submit failed: $e'))); }
  }

  @override
  @override
  Widget build(BuildContext context) {
    if (_submitted) return Scaffold(backgroundColor: const Color(0xFFF5FAFC), appBar: AppBar(backgroundColor: navy, foregroundColor: Colors.white, title: const Text('Exam Result')), body: Center(child: Card(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.check_circle, color: cyan, size: 56), const SizedBox(height: 12), const Text('Exam Submitted', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), Text('Your score: ${_score.toStringAsFixed(2)} / ${_settings['totalMarks'] ?? 0}'), const SizedBox(height: 8), const Text('Paragraph answers may be evaluated by the administrator.')])))));
    if (!_started) return Scaffold(backgroundColor: const Color(0xFFF5FAFC), appBar: AppBar(backgroundColor: navy, foregroundColor: Colors.white, title: const Text('Exam Login')), body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: ListView(padding: const EdgeInsets.all(22), shrinkWrap: true, children: [Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(20)), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('SANABIL ONLINE EXAM', style: TextStyle(color: cyan, fontWeight: FontWeight.w900)), SizedBox(height: 8), Text('Enter your registration number or registered phone number.', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))])), const SizedBox(height: 18), TextField(controller: _login, decoration: const InputDecoration(labelText: 'Registration Number / Phone Number', border: OutlineInputBorder(), prefixIcon: Icon(Icons.verified_user))), if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Colors.red))), const SizedBox(height: 16), SizedBox(height: 52, child: FilledButton(onPressed: _busy ? null : _verifyAndStart, style: FilledButton.styleFrom(backgroundColor: cyan), child: _busy ? const CircularProgressIndicator(color: Colors.white) : const Text('VERIFY & START EXAM')))]))));
    final mins = (_secondsLeft ~/ 60).toString().padLeft(2, '0'), secs = (_secondsLeft % 60).toString().padLeft(2, '0');
    return Scaffold(backgroundColor: const Color(0xFFF5FAFC), appBar: AppBar(backgroundColor: navy, foregroundColor: Colors.white, title: const Text('Online Exam'), actions: [Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('$mins:$secs', style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white))))]), body: ListView(padding: const EdgeInsets.all(16), children: [Text('${_registration?['participantName'] ?? ''} • ${_registration?['registrationNumber'] ?? ''}', style: const TextStyle(color: navy, fontWeight: FontWeight.bold)), const SizedBox(height: 12), ..._questions.asMap().entries.map((entry) { final id = entry.value.id, d = entry.value.data(), type = '${d['type'] ?? 'mcq'}', options = (d['options'] as List? ?? []).map((e) => '$e').toList(); return Card(margin: const EdgeInsets.only(bottom: 14), child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('QUESTION ${entry.key + 1} • ${d['marks'] ?? 1} MARKS', style: const TextStyle(color: cyan, fontWeight: FontWeight.w900, fontSize: 12)), const SizedBox(height: 8), Text('${d['question'] ?? ''}', style: const TextStyle(color: navy, fontSize: 17, fontWeight: FontWeight.w700)), const SizedBox(height: 10), if (type == 'mcq' || type == 'true_false') ...options.asMap().entries.map((o) => RadioListTile<int>(contentPadding: EdgeInsets.zero, value: o.key, groupValue: _answers[id] as int?, title: Text(o.value), onChanged: (v) => setState(() => _answers[id] = v))), if (type == 'multiple_select') ...options.asMap().entries.map((o) { final selected = (_answers[id] as List? ?? []).cast<int>(); return CheckboxListTile(contentPadding: EdgeInsets.zero, value: selected.contains(o.key), title: Text(o.value), onChanged: (v) => setState(() { final next = [...selected]; if (v == true) { next.add(o.key); } else { next.remove(o.key); } _answers[id] = next; })); }), if (type == 'short_answer' || type == 'paragraph') TextField(minLines: type == 'paragraph' ? 4 : 1, maxLines: type == 'paragraph' ? 8 : 2, decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Type your answer'), onChanged: (v) => _answers[id] = v)]))); }), const SizedBox(height: 12), SizedBox(height: 54, child: FilledButton.icon(onPressed: () => _submit(), icon: const Icon(Icons.send), label: const Text('SUBMIT EXAM'), style: FilledButton.styleFrom(backgroundColor: cyan, foregroundColor: Colors.white))) ]));
  }
}

