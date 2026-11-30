import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'course_registration_form_screen.dart';

class CourseRegistrationScreen extends StatelessWidget {
  const CourseRegistrationScreen({super.key});

  static const Color navy = Color(0xFF0D2542);
  static const Color cyan = Color(0xFF08AEBB);

  static const String whatsappEnquiry =
      'https://wa.me/message/L6SCJKFWNKOUO1';

  Future<void> _openWhatsApp(BuildContext context) async {
    final uri = Uri.parse(whatsappEnquiry);

    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('WhatsApp തുറക്കാൻ കഴിഞ്ഞില്ല. വീണ്ടും ശ്രമിക്കുക.'),
        ),
      );
    }
  }

  void _openRegistrationForm(
      BuildContext context, {
        required String courseId,
        required String courseTitle,
      }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CourseRegistrationFormScreen(
          courseId: courseId,
          courseTitle: courseTitle,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5FAFC),
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: const Text(
          'Course Registration',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Course introduction
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0D2542),
                  Color(0xFF153C61),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'വിജ്ഞാനദാഹികൾക്കായി ഒരു സുവർണാവസരം! 🌙',
                  style: TextStyle(
                    color: Color(0xFF16E6F4),
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  '📖 ദീൻ പഠിക്കാം — എവിടെയിരുന്നും, ഏതു സമയവും!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    height: 1.5,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  '🔰 മർകസ് സനാബിലുൽ ഉലൂം അവതരിപ്പിക്കുന്നു…\n\n'
                      '🕌 വ്യവസ്ഥാപിത ഓൺലൈൻ ഇസ്ലാമിക് പഠനം\n'
                      '📌 പ്രായഭേദമന്യേ ഏവർക്കും\n'
                      '📌 ലോകത്തിന്റെ ഏത് കോണിൽ നിന്നുമാകാം\n'
                      '📌 സൗകര്യപ്രകാരം പഠിക്കാവുന്ന\n'
                      '📌 സർട്ടിഫിക്കറ്റ് കോഴ്സുകൾ\n\n'
                      '📖 സലഫി മൻഹജ് പ്രകാരം\n'
                      'ശാസ്ത്രീയവും ക്രമബദ്ധവുമായ\n'
                      'കുറ്റമറ്റ സിലബസ്',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.65,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Syllabus
          const _InfoCard(
            title: '📘 സിലബസിൽ ഉൾപ്പെടുന്ന പ്രധാന വിഷയങ്ങൾ',
            child: Text(
              '🔹 ഖുർആൻ\n'
                  '🔹 അഖീദ\n'
                  '🔹 ഫിഖ്ഹ്\n'
                  '🔹 ഹിഫ്‌ദ്\n'
                  '🔹 ഹദീസ്\n'
                  '🔹 അദ്കാർ\n'
                  '🔹 തഫ്സീർ\n'
                  '🔹 ഖസ്വസ്\n'
                  '🔹 ആദാബ്\n'
                  '🔹 ലുഗത്\n'
                  '   ▫️ നഹ്‌വ്\n'
                  '   ▫️ സ്വർഫ്\n'
                  '   ▫️ ബാലാഗ\n'
                  '🔹 തജ്‌വീദ്\n'
                  '🔹 ഉലൂമുൽ ഖുർആൻ\n'
                  '🔹 ഉസൂലുൽ ഹദീസ്\n'
                  '🔹 ഉസൂലുൽ ഫിഖ്ഹ്',
              style: TextStyle(
                height: 1.7,
                color: Color(0xFF42566A),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Certification
          const _InfoCard(
            title: '🎓 സർട്ടിഫിക്കേഷൻ',
            child: Text(
              'ശരീഅഃ – ആലിമിയ്യഃ – ഫദീല\n\n'
                  'കോഴ്സുകൾ വിജയകരമായി പൂർത്തിയാക്കുന്നവർക്ക്\n'
                  'സനാബിലി / സനാബിലിയ്യ ബിരുദം',
              style: TextStyle(
                height: 1.65,
                color: Color(0xFF42566A),
              ),
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'രജിസ്ട്രേഷൻ',
            style: TextStyle(
              color: navy,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 12),

          // Live Class registration
          _RegistrationButton(
            title: 'SANABIL LIVE CLASS',
            subtitle: 'Live Class-ൽ പങ്കെടുക്കാൻ രജിസ്റ്റർ ചെയ്യുക',
            icon: Icons.video_camera_front_rounded,
            color: cyan,
            onTap: () {
              _openRegistrationForm(
                context,
                courseId: 'live_class',
                courseTitle: 'SANABIL LIVE CLASS',
              );
            },
          ),

          const SizedBox(height: 10),

          // Without Class registration
          _RegistrationButton(
            title: 'SANABIL WITHOUT CLASS',
            subtitle: 'Without Class കോഴ്സിനായി രജിസ്റ്റർ ചെയ്യുക',
            icon: Icons.menu_book_rounded,
            color: const Color(0xFF3B82F6),
            onTap: () {
              _openRegistrationForm(
                context,
                courseId: 'without_class',
                courseTitle: 'SANABIL WITHOUT CLASS',
              );
            },
          ),

          const SizedBox(height: 18),

          // WhatsApp enquiry
          _RegistrationButton(
            title: 'WhatsApp Enquiry',
            subtitle: 'കൂടുതൽ വിവരങ്ങൾക്ക് WhatsApp ചെയ്യുക',
            icon: Icons.chat_rounded,
            color: const Color(0xFF159B62),
            onTap: () => _openWhatsApp(context),
          ),

          const SizedBox(height: 18),

          // Closing message
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: navy,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Text(
              'ഇന്ന് തന്നെ രജിസ്റ്റർ ചെയ്യൂ —\n'
                  'ദീനി അറിവിന്റെ യാത്ര ആരംഭിക്കൂ!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w900,
                height: 1.6,
              ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// Information card
class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE0EDF1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: CourseRegistrationScreen.navy,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

// Registration button
class _RegistrationButton extends StatelessWidget {
  const _RegistrationButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFE0EDF1),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 25,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: CourseRegistrationScreen.navy,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFF647789),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: color,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}