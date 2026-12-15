import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'other_activity_exam_customer_screen.dart';

/// Customer exam directory. Exam settings' published flag alone controls
/// visibility; parent activity publication/registration flags are not checked.
class SanabilExamsScreen extends StatelessWidget {
  const SanabilExamsScreen({super.key});

  static const Color _navy = Color(0xFF0D2542);
  static const Color _cyan = Color(0xFF08AEBB);

  @override
  Widget build(BuildContext context) {
    final activities = FirebaseFirestore.instance
        .collection('other_activities')
        .snapshots();

    return Scaffold(
      backgroundColor: const Color(0xFFF5FAFC),
      appBar: AppBar(
        title: const Text('Sanabil Exams'),
        backgroundColor: _navy,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: activities,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Exams could not be loaded. Please try again later.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: _cyan));
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No exams are currently available.'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final activityDoc = docs[index];
              return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: activityDoc.reference
                    .collection('exam')
                    .doc('settings')
                    .snapshots(),
                builder: (context, settingsSnapshot) {
                  if (settingsSnapshot.hasError || !settingsSnapshot.hasData) {
                    return const SizedBox.shrink();
                  }
                  final settingsDoc = settingsSnapshot.data!;
                  if (!settingsDoc.exists) return const SizedBox.shrink();
                  final settings = settingsDoc.data() ?? <String, dynamic>{};
                  if (settings['published'] != true) {
                    return const SizedBox.shrink();
                  }

                  final activity = activityDoc.data();
                  final title = '${activity['title'] ?? 'Sanabil Exam'}';
                  return Card(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      leading: const CircleAvatar(
                        backgroundColor: Color(0x1F08AEBB),
                        child: Icon(Icons.school_rounded, color: _cyan),
                      ),
                      title: Text(
                        title,
                        style: const TextStyle(
                          color: _navy,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        '${settings['durationMinutes'] ?? 30} minutes'
                        '  •  ${settings['totalMarks'] ?? 0} marks',
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 17,
                        color: _cyan,
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => OtherActivityExamCustomerScreen(
                            activityId: activityDoc.id,
                            activityTitle: title,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
