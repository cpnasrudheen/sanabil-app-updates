import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class CourseRegistrationAdminScreen extends StatefulWidget {
  const CourseRegistrationAdminScreen({super.key});

  @override
  State<CourseRegistrationAdminScreen> createState() => _CourseRegistrationAdminScreenState();
}

class _CourseRegistrationAdminScreenState extends State<CourseRegistrationAdminScreen> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5FAFC),
        appBar: AppBar(
          title: const Text('Course Registration Management', style: TextStyle(fontWeight: FontWeight.w800)),
          backgroundColor: const Color(0xFF0D2542), foregroundColor: Colors.white,
          bottom: const TabBar(
            indicatorColor: Color(0xFF08AEBB),
            indicatorWeight: 3,
            labelColor: Color(0xFF08AEBB),
            unselectedLabelColor: Color(0xFF7890A6),
            tabs: [
              Tab(icon: Icon(Icons.people_alt_rounded), text: 'Registrations'),
              Tab(icon: Icon(Icons.tune_rounded), text: 'Course Settings'),
            ],
          ),
        ),
        body: const TabBarView(children: [_RegistrationsTab(), _CourseSettingsTab()]),
      ),
    );
  }
}

class _RegistrationsTab extends StatefulWidget {
  const _RegistrationsTab();
  @override
  State<_RegistrationsTab> createState() => _RegistrationsTabState();
}

class _RegistrationsTabState extends State<_RegistrationsTab> {
  final _search = TextEditingController();
  String _course = 'all';
  String _status = 'all';
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Column(
        children: [
          // Search and filters use an opaque white surface so dropdown options
          // remain readable on Windows desktop and do not blend into the page.
          Container(
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFD8EAF0)),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: Color(0xFF10233F), fontSize: 14),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF607789)),
                    hintText: 'Search name / phone',
                    hintStyle: const TextStyle(color: Color(0xFF8294A3)),
                    filled: true,
                    fillColor: const Color(0xFFF8FBFD),
                    contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFD5E3EA)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFD5E3EA)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFF08AEBB), width: 1.6),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final courseDropdown = _buildFilterDropdown(
                      label: 'Course',
                      value: _course,
                      items: const [
                        DropdownMenuItem(value: 'all', child: Text('All courses')),
                        DropdownMenuItem(value: 'live_class', child: Text('Live Class')),
                        DropdownMenuItem(value: 'without_class', child: Text('Without Class')),
                      ],
                      onChanged: (value) => setState(() => _course = value ?? 'all'),
                    );
                    final statusDropdown = _buildFilterDropdown(
                      label: 'Status',
                      value: _status,
                      items: const [
                        DropdownMenuItem(value: 'all', child: Text('All statuses')),
                        DropdownMenuItem(value: 'pending', child: Text('Pending')),
                        DropdownMenuItem(value: 'approved', child: Text('Approved')),
                        DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
                      ],
                      onChanged: (value) => setState(() => _status = value ?? 'all'),
                    );
                    if (constraints.maxWidth < 620) {
                      return Column(
                        children: [
                          courseDropdown,
                          const SizedBox(height: 10),
                          statusDropdown,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: courseDropdown),
                        const SizedBox(width: 10),
                        Expanded(child: statusDropdown),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('courseRegistrations').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final query = _search.text.trim().toLowerCase();
              final docs = snapshot.data!.docs.where((doc) {
                final d = doc.data();
                final course = (d['courseId'] ?? '').toString();
                final status = (d['status'] ?? 'pending').toString();
                final name = (d['nameEnglish'] ?? d['Name in English(Block Letters)'] ?? '').toString().toLowerCase();
                final phone = (d['phoneNumber'] ?? d['Phone Number'] ?? '').toString().toLowerCase();
                return (_course == 'all' || course == _course) && (_status == 'all' || status == _status) && (query.isEmpty || name.contains(query) || phone.contains(query));
              }).toList();
              docs.sort((a, b) {
                final at = a.data()['createdAt']; final bt = b.data()['createdAt'];
                final ad = at is Timestamp ? at.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
                final bd = bt is Timestamp ? bt.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
                return bd.compareTo(ad);
              });
              if (docs.isEmpty) return const Center(child: Text('No registrations found.'));
              return ListView.builder(itemCount: docs.length, itemBuilder: (context, index) {
                final doc = docs[index]; final d = doc.data();
                final name = (d['nameEnglish'] ?? d['Name in English(Block Letters)'] ?? 'Name not entered').toString();
                final phone = (d['phoneNumber'] ?? d['Phone Number'] ?? '').toString();
                final courseName = (d['courseName'] ?? (d['courseId'] == 'live_class' ? 'SANABIL LIVE CLASS' : 'SANABIL WITHOUT CLASS')).toString();
                final status = (d['status'] ?? 'pending').toString();
                return Card(
                    elevation: 0,
                    color: Colors.white,
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xFFDCEAF0)),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF0D2542),
                        child: Text('${index + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      ),
                      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF10233F))),
                      subtitle: Text('$courseName\n$phone • ${status.toUpperCase()}', maxLines: 2, style: const TextStyle(color: Color(0xFF526B80), height: 1.35)),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(onSelected: (v) async {
                        if (v == 'edit') await _editRegistration(context, doc.id, d);
                        if (v == 'delete') await _deleteRegistration(context, doc.id);
                        if (v == 'approve' || v == 'reject' || v == 'pending') {
                          await doc.reference.update({'status': v == 'approve' ? 'approved' : v == 'reject' ? 'rejected' : 'pending', 'updatedAt': FieldValue.serverTimestamp()});
                        }
                      }, itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit details')), PopupMenuItem(value: 'approve', child: Text('Approve')), PopupMenuItem(value: 'reject', child: Text('Reject')), PopupMenuItem(value: 'pending', child: Text('Set Pending')), PopupMenuItem(value: 'delete', child: Text('Delete'))]),
                      onTap: () => _editRegistration(context, doc.id, d),
                    ));
              });
            },
          )),
        ]);
  }

  Widget _buildFilterDropdown({
    required String label,
    required String value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      menuMaxHeight: 320,
      dropdownColor: Colors.white,
      elevation: 8,
      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF526B80)),
      style: const TextStyle(
        color: Color(0xFF10233F),
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF607789), fontSize: 12),
        floatingLabelStyle: const TextStyle(color: Color(0xFF078E9B), fontSize: 12),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFD5E3EA)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFD5E3EA)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF08AEBB), width: 1.6),
        ),
      ),
      items: items.map((item) {
        return DropdownMenuItem<String>(
          value: item.value,
          child: DefaultTextStyle(
            style: const TextStyle(color: Color(0xFF10233F), fontSize: 14),
            child: item.child!,
          ),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }

  Future<void> _editRegistration(BuildContext context, String id, Map<String, dynamic> data) async {
    final fields = <String, TextEditingController>{};
    final keys = data.keys.where((k) => !['createdAt', 'updatedAt'].contains(k)).toList()..sort();
    for (final key in keys) {
      final value = data[key];
      if (value is String || value == null || value is num || value is bool) fields[key] = TextEditingController(text: value?.toString() ?? '');
    }
    final save = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Edit Registration'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: fields.entries.map((e) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextField(
                controller: e.value,
                maxLines: e.key.toLowerCase().contains('address') ? 3 : 1,
                decoration: InputDecoration(labelText: e.key, border: const OutlineInputBorder()),
              ),
            )).toList(),
          ),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save'))],
    ));
    if (save == true) {
      final updated = <String, dynamic>{};
      for (final entry in fields.entries) {
        final original = data[entry.key];
        final text = entry.value.text;
        if (original is bool) updated[entry.key] = text.toLowerCase() == 'true';
        else if (original is num) updated[entry.key] = num.tryParse(text) ?? original;
        else updated[entry.key] = text;
      }
      updated['updatedAt'] = FieldValue.serverTimestamp();
      await FirebaseFirestore.instance.collection('courseRegistrations').doc(id).update(updated);
    }
    for (final c in fields.values) { c.dispose(); }
  }

  Future<void> _deleteRegistration(BuildContext context, String id) async {
    final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Delete registration?'), content: const Text('ഈ അപേക്ഷ സ്ഥിരമായി delete ചെയ്യണോ?'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete'))]));
    if (yes == true) await FirebaseFirestore.instance.collection('courseRegistrations').doc(id).delete();
  }
}

class _CourseSettingsTab extends StatelessWidget {
  const _CourseSettingsTab();
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(14), children: [
    const Text('Course settings shown on the public registration page.', style: TextStyle(color: Color(0xFF536779))),
    const SizedBox(height: 12),
    const _CoursePageContentCard(),
    const SizedBox(height: 12),
    _CourseSettingsCard(courseId: 'live_class', defaultTitle: 'SANABIL LIVE CLASS', defaultSubtitle: 'Live Class-ൽ പങ്കെടുക്കാൻ രജിസ്റ്റർ ചെയ്യുക'),
    _CourseSettingsCard(courseId: 'without_class', defaultTitle: 'SANABIL WITHOUT CLASS', defaultSubtitle: 'Without Class കോഴ്സിനായി രജിസ്റ്റർ ചെയ്യുക'),
  ]);
}

class _CoursePageContentCard extends StatefulWidget {
  const _CoursePageContentCard();
  @override
  State<_CoursePageContentCard> createState() => _CoursePageContentCardState();
}

class _CoursePageContentCardState extends State<_CoursePageContentCard> {
  final Map<String, TextEditingController> _fields = {
    'headline': TextEditingController(text: 'വിജ്ഞാനദാഹികൾക്കായി ഒരു സുവർണാവസരം! 🌙'),
    'subheadline': TextEditingController(text: '📖 ദീൻ പഠിക്കാം — എവിടെയിരുന്നും, ഏതു സമയവും!'),
    'introText': TextEditingController(text: '🔰 മർകസ് സനാബിലുൽ ഉലൂം അവതരിപ്പിക്കുന്നു…\n\n🕌 വ്യവസ്ഥാപിത ഓൺലൈൻ ഇസ്ലാമിക് പഠനം\n📌 പ്രായഭേദമന്യേ ഏവർക്കും\n📌 ലോകത്തിന്റെ ഏത് കോണിൽ നിന്നുമാകാം\n📌 സൗകര്യപ്രകാരം പഠിക്കാവുന്ന\n📌 സർട്ടിഫിക്കറ്റ് കോഴ്സുകൾ\n\n📖 സലഫി മൻഹജ് പ്രകാരം\nശാസ്ത്രീയവും ക്രമബദ്ധവുമായ\nകുറ്റമറ്റ സിലബസ്'),
    'syllabusText': TextEditingController(text: '🔹 ഖുർആൻ\n🔹 അഖീദ\n🔹 ഫിഖ്ഹ്\n🔹 ഹിഫ്‌ദ്\n🔹 ഹദീസ്\n🔹 അദ്കാർ\n🔹 തഫ്സീർ\n🔹 ഖസ്വസ്\n🔹 ആദാബ്\n🔹 ലുഗത്\n   ▫️ നഹ്‌വ്\n   ▫️ സ്വർഫ്\n   ▫️ ബാലാഗ\n🔹 തജ്‌വീദ്\n🔹 ഉലൂമുൽ ഖുർആൻ\n🔹 ഉസൂലുൽ ഹദീസ്\n🔹 ഉസൂലുൽ ഫിഖ്ഹ്'),
    'certificationText': TextEditingController(text: 'ശരീഅഃ – ആലിമിയ്യഃ – ഫദീല\n\nകോഴ്സുകൾ വിജയകരമായി പൂർത്തിയാക്കുന്നവർക്ക്\nസനാബിലി / സനാബിലിയ്യ ബിരുദം'),
    'closingText': TextEditingController(text: 'ഇന്ന് തന്നെ രജിസ്റ്റർ ചെയ്യൂ —\nദീനി അറിവിന്റെ യാത്ര ആരംഭിക്കൂ!'),
  };
  bool _loaded = false;
  @override
  void dispose() { for (final c in _fields.values) { c.dispose(); } super.dispose(); }

  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('coursePageContent').doc('main').snapshots(),
    builder: (context, snapshot) {
      final data = snapshot.data?.data() ?? <String, dynamic>{};
      if (!_loaded && snapshot.hasData) {
        for (final entry in _fields.entries) {
          if (data[entry.key] is String) entry.value.text = data[entry.key] as String;
        }
        _loaded = true;
      }
      final fieldWidgets = _fields.entries.map((entry) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            controller: entry.value,
            maxLines: entry.key == 'headline' || entry.key == 'subheadline' ? 2 : 5,
            decoration: InputDecoration(
              labelText: entry.key,
              border: const OutlineInputBorder(),
            ),
          ),
        );
      }).toList();
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Public Course Page Content', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF0D2542))),
              const SizedBox(height: 10),
              ...fieldWidgets,
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: () async {
                    final values = <String, dynamic>{for (final e in _fields.entries) e.key: e.value.text.trim()};
                    values['updatedAt'] = FieldValue.serverTimestamp();
                    await FirebaseFirestore.instance.collection('coursePageContent').doc('main').set(values, SetOptions(merge: true));
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Public page content saved.')));
                  },
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('Save Page Content'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _CourseSettingsCard extends StatefulWidget {
  const _CourseSettingsCard({required this.courseId, required this.defaultTitle, required this.defaultSubtitle});
  final String courseId; final String defaultTitle; final String defaultSubtitle;
  @override
  State<_CourseSettingsCard> createState() => _CourseSettingsCardState();
}

class _CourseSettingsCardState extends State<_CourseSettingsCard> {
  final _title = TextEditingController(); final _subtitle = TextEditingController(); final _description = TextEditingController();
  bool _loaded = false; bool _enabled = true; bool _open = true;
  @override
  void dispose() { _title.dispose(); _subtitle.dispose(); _description.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('courses').doc(widget.courseId).snapshots(),
    builder: (context, snapshot) {
      final d = snapshot.data?.data() ?? <String, dynamic>{};
      if (!_loaded && snapshot.hasData) {
        _title.text = (d['title'] ?? widget.defaultTitle).toString();
        _subtitle.text = (d['subtitle'] ?? widget.defaultSubtitle).toString();
        _description.text = (d['description'] ?? '').toString();
        _enabled = d['enabled'] != false; _open = d['registrationOpen'] != false; _loaded = true;
      }
      return Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.defaultTitle, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF0D2542))),
        const SizedBox(height: 12),
        TextField(controller: _title, decoration: const InputDecoration(labelText: 'Course title', border: OutlineInputBorder())),
        const SizedBox(height: 10), TextField(controller: _subtitle, decoration: const InputDecoration(labelText: 'Button subtitle', border: OutlineInputBorder())),
        const SizedBox(height: 10), TextField(controller: _description, maxLines: 4, decoration: const InputDecoration(labelText: 'Course description (optional)', border: OutlineInputBorder())),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Show course on public page'), value: _enabled, onChanged: (v) => setState(() => _enabled = v)),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Accept new registrations'), value: _open, onChanged: (v) => setState(() => _open = v)),
        Align(alignment: Alignment.centerRight, child: FilledButton.icon(onPressed: () async {
          await FirebaseFirestore.instance.collection('courses').doc(widget.courseId).set({'title': _title.text.trim(), 'subtitle': _subtitle.text.trim(), 'description': _description.text.trim(), 'enabled': _enabled, 'registrationOpen': _open, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Course settings saved.')));
        }, icon: const Icon(Icons.save_rounded), label: const Text('Save'))),
      ])));
    },
  );
}