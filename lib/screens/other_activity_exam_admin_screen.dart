import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Admin exam builder for one Other Activity.
/// Data is stored under other_activities/{activityId}/exam_questions and exam/settings.
class OtherActivityExamAdminScreen extends StatelessWidget {
  const OtherActivityExamAdminScreen({super.key, required this.activityId, required this.activityTitle});
  final String activityId;
  final String activityTitle;

  static const navy = Color(0xFF0D2542);
  static const cyan = Color(0xFF08AEBB);
  CollectionReference<Map<String, dynamic>> get _questions => FirebaseFirestore.instance
      .collection('other_activities').doc(activityId).collection('exam_questions');
  DocumentReference<Map<String, dynamic>> get _settings => FirebaseFirestore.instance
      .collection('other_activities').doc(activityId).collection('exam').doc('settings');

  Future<void> _editSettings(BuildContext context, Map<String, dynamic> current) async {
    final duration = TextEditingController(text: '${current['durationMinutes'] ?? 30}');
    final total = TextEditingController(text: '${current['totalMarks'] ?? 0}');
    final pass = TextEditingController(text: '${current['passingMarks'] ?? 0}');
    final negative = TextEditingController(text: '${current['negativeMarks'] ?? 0}');
    final start = TextEditingController(text: '${current['startAtText'] ?? ''}');
    final end = TextEditingController(text: '${current['endAtText'] ?? ''}');
    bool published = current['published'] == true;
    final result = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setLocal) => AlertDialog(
        title: const Text('Exam Settings'), content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      _field(duration, 'Duration (minutes)', number: true), _field(total, 'Total Marks', number: true),
      _field(pass, 'Passing Marks', number: true), _field(negative, 'Negative Marks per wrong answer', number: true),
      _field(start, 'Start time note (optional)'), _field(end, 'End time note (optional)'),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Publish Exam'), value: published, onChanged: (v) => setLocal(() => published = v)),
    ]))), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save'))])));
    if (result == true) {
      await _settings.set({'durationMinutes': int.tryParse(duration.text) ?? 30, 'totalMarks': double.tryParse(total.text) ?? 0,
        'passingMarks': double.tryParse(pass.text) ?? 0, 'negativeMarks': double.tryParse(negative.text) ?? 0,
        'startAtText': start.text.trim(), 'endAtText': end.text.trim(), 'published': published, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    }
    for (final c in [duration,total,pass,negative,start,end]) { c.dispose(); }
  }

  static Widget _field(TextEditingController c, String label, {bool number = false}) => Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(controller: c, keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text, decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true)));

  Future<void> _addQuestion(BuildContext context, {String? id, Map<String,dynamic>? data}) async {
    final q = TextEditingController(text: '${data?['question'] ?? ''}');
    final marks = TextEditingController(text: '${data?['marks'] ?? 1}');
    final explanation = TextEditingController(text: '${data?['explanation'] ?? ''}');
    final optionControllers = List.generate(4, (i) => TextEditingController(text: ((data?['options'] as List?)?.length ?? 0) > i ? '${(data!['options'] as List)[i]}' : ''));
    String type = '${data?['type'] ?? 'mcq'}';
    int correct = (data?['correctIndex'] as num?)?.toInt() ?? 0;
    final multi = <int>{...((data?['correctIndexes'] as List? ?? const []).whereType<num>().map((e) => e.toInt()))};
    final answer = TextEditingController(text: '${data?['correctAnswer'] ?? ''}');
    final result = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setLocal) => AlertDialog(
        title: Text(id == null ? 'Add Question' : 'Edit Question'), content: SizedBox(width: 520, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      DropdownButtonFormField<String>(value: type, decoration: const InputDecoration(labelText: 'Question type', border: OutlineInputBorder()), items: const [DropdownMenuItem(value:'mcq',child:Text('Multiple Choice')), DropdownMenuItem(value:'multiple_select',child:Text('Multiple Select')), DropdownMenuItem(value:'true_false',child:Text('True / False')), DropdownMenuItem(value:'short_answer',child:Text('Short Answer')), DropdownMenuItem(value:'paragraph',child:Text('Paragraph Answer'))], onChanged: (v) => setLocal(() => type = v ?? 'mcq')),
      const SizedBox(height: 12), _field(q, 'Question'), _field(marks, 'Marks', number: true),
      if (['mcq','multiple_select','true_false'].contains(type)) ...[
        if (type == 'true_false') ...['True','False'].asMap().entries.map((e) => RadioListTile<int>(contentPadding: EdgeInsets.zero, title: Text(e.value), value: e.key, groupValue: correct, onChanged: (v) => setLocal(() => correct = v ?? 0)))
        else ...List.generate(4, (i) => Row(children: [Expanded(child: TextField(controller: optionControllers[i], decoration: InputDecoration(labelText: 'Option ${String.fromCharCode(65+i)}', isDense: true))), type == 'mcq' ? Radio<int>(value:i, groupValue:correct, onChanged:(v)=>setLocal(()=>correct=v??0)) : Checkbox(value:multi.contains(i), onChanged:(v)=>setLocal(() { if(v==true) {multi.add(i);} else {multi.remove(i);} }))])) ,
        const Align(alignment: Alignment.centerLeft, child: Text('Select the correct answer(s)', style: TextStyle(fontSize: 12, color: Colors.black54))),
      ] else _field(answer, 'Expected answer (optional)'),
      _field(explanation, 'Explanation (optional)'),
    ]))), actions: [TextButton(onPressed:()=>Navigator.pop(ctx,false), child: const Text('Cancel')), FilledButton(onPressed:()=>Navigator.pop(ctx,true), child: const Text('Save Question'))])));
    if (result == true && q.text.trim().isNotEmpty) {
      final options = type == 'true_false' ? ['True','False'] : optionControllers.map((e)=>e.text.trim()).where((e)=>e.isNotEmpty).toList();
      final payload = <String,dynamic>{'question':q.text.trim(),'type':type,'marks':double.tryParse(marks.text)??1,'options':options,'explanation':explanation.text.trim(),'correctAnswer':answer.text.trim(),'updatedAt':FieldValue.serverTimestamp()};
      if(type=='mcq') payload['correctIndex']=correct;
      if(type=='multiple_select') payload['correctIndexes']=multi.toList()..sort();
      if(type=='true_false') payload['correctIndex']=correct;
      if(id==null) { payload['createdAt']=FieldValue.serverTimestamp(); await _questions.add(payload); } else { await _questions.doc(id).set(payload, SetOptions(merge:true)); }
    }
    for(final c in [q,marks,explanation,answer,...optionControllers]) { c.dispose(); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: const Color(0xFFF5FAFC), appBar: AppBar(title: const Text('Exam Management'), backgroundColor: navy, foregroundColor: Colors.white),
      floatingActionButton: FloatingActionButton.extended(backgroundColor: cyan, foregroundColor: Colors.white, onPressed: ()=>_addQuestion(context), icon: const Icon(Icons.add), label: const Text('Add Question')),
      body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 950), child: ListView(padding: const EdgeInsets.all(18), children: [
        Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('ACTIVITY EXAM', style: TextStyle(color: cyan, fontWeight: FontWeight.w900, letterSpacing: 1)), const SizedBox(height: 8), Text(activityTitle, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)), const SizedBox(height: 8), const Text('Create questions and publish the exam separately from registration.', style: TextStyle(color: Colors.white70))]),),
        const SizedBox(height: 14), StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:_settings.snapshots(), builder:(context,s){final d=s.data?.data()??{}; return Card(child: ListTile(leading: const Icon(Icons.tune,color:cyan), title: const Text('Exam Settings'), subtitle: Text('Duration: ${d['durationMinutes']??30} min  •  Total: ${d['totalMarks']??0} marks  •  ${d['published']==true?'PUBLISHED':'NOT PUBLISHED'}'), trailing: const Icon(Icons.edit), onTap:()=>_editSettings(context,d)));}),
        const SizedBox(height: 8), const Text('QUESTIONS', style: TextStyle(color:navy,fontWeight:FontWeight.w900,letterSpacing:1)),
        StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:_questions.orderBy('createdAt').snapshots(), builder:(context,s){if(s.hasError)return const Padding(padding:EdgeInsets.all(20),child:Text('Could not load questions.')); if(!s.hasData)return const Center(child:CircularProgressIndicator()); final docs=s.data!.docs; if(docs.isEmpty)return const Padding(padding:EdgeInsets.all(24),child:Text('No questions added yet.')); return Column(children:docs.asMap().entries.map((entry){final doc=entry.value;final d=doc.data();return Card(child:ListTile(leading: CircleAvatar(backgroundColor:cyan.withOpacity(.12),child:Text('${entry.key+1}',style:const TextStyle(color:navy,fontWeight:FontWeight.bold))), title:Text('${d['question']??''}'), subtitle:Text('${d['type']??''} • ${d['marks']??1} marks'), trailing:PopupMenuButton<String>(onSelected:(v)async{if(v=='edit'){await _addQuestion(context,id:doc.id,data:d);}else if(v=='delete'){await doc.reference.delete();}},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Edit')),PopupMenuItem(value:'delete',child:Text('Delete'))])));}).toList());}),
        const SizedBox(height: 90),
      ]))));
}
