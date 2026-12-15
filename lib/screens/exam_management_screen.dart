import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'other_activity_exam_admin_screen.dart';

/// Independent admin entry point for all Sanabil exams.
/// Exam visibility/management is not controlled by activity publish or registration settings.
class ExamManagementScreen extends StatelessWidget {
  const ExamManagementScreen({super.key});

  static const _navy = Color(0xFF0D2542);
  static const _cyan = Color(0xFF08AEBB);

  @override
  Widget build(BuildContext context) {
    final activities = FirebaseFirestore.instance.collection('other_activities');

    return Scaffold(
      backgroundColor: const Color(0xFFF5FAFC),
      appBar: AppBar(
        title: const Text('Exam Management'),
        backgroundColor: _navy,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: activities.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Exams could not be loaded. Please try again.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: _cyan));
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No activities found to create exams.'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final activity = docs[index];
              final data = activity.data();
              final title = '${data['title'] ?? 'Untitled Activity'}';

              return Card(
                color: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: activity.reference.collection('exam').doc('settings').snapshots(),
                  builder: (context, settingsSnapshot) {
                    final settings = settingsSnapshot.data?.data() ?? {};
                    final published = settings['published'] == true;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor: _cyan.withOpacity(.12),
                        child: const Icon(Icons.quiz_rounded, color: _cyan),
                      ),
                      title: Text(title, style: const TextStyle(color: _navy, fontWeight: FontWeight.w800)),
                      subtitle: Text(published ? 'EXAM PUBLISHED' : 'EXAM NOT PUBLISHED'),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 17, color: _cyan),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => OtherActivityExamAdminScreen(
                            activityId: activity.id,
                            activityTitle: title,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
