import 'package:flutter/material.dart';

import '../widgets/google_form_embed.dart';

class ExamFeePaymentScreen extends StatelessWidget {
  const ExamFeePaymentScreen({super.key});

  static const Color navy = Color(0xFF0D2542);
  static const Color cyan = Color(0xFF08AEBB);

  // The Google Form itself is embedded below. Its live questions and Submit
  // button remain managed by Google Forms and responses go to its response sheet.
  static const String formUrl = 'https://forms.gle/StgvXDXuANWiqvwVA';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5FAFC),
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: const Text(
          'Exam Fee Payment',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: navy,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'വിജ്ഞാപനം',
                  style: TextStyle(
                    color: Color(0xFF16E6F4),
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'മർകസ് സനാബിലുല്‍ ഉലൂം നടത്തിവരുന്ന ഇസ്‌ലാം സമ്പൂര്‍ണ പാഠ്യപദ്ധതി സിലബസ് അടിസ്ഥാനപ്പെടുത്തിയുള്ള കോഴ്സിന്റെ 2026 ഡിസംബർ മാസത്തിലെ സെമസ്റ്റര്‍ പരീക്ഷ തിയ്യതി പ്രഖ്യാപിച്ചു.',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.55,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  '2026 ഡിസംബർ 27 ഞായർ, ഇന്ത്യൻ സമയം രാവിലെ 08:00 മുതൽ 11:00 വരെ. ജി.സി.സി., ഇന്ത്യ, മറ്റു രാഷ്ട്രങ്ങളിൽ ഓൺലൈനായി പരീക്ഷ നടക്കും.',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.55,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _NoticeSection(
            title: 'പരീക്ഷാ രീതി',
            text:
            '1, 2, 3, 4 സെമസ്റ്റർ പരീക്ഷകൾ Multiple Choice ചോദ്യങ്ങളായും 5, 6 സെമസ്റ്റർ പരീക്ഷകൾ Descriptive ചോദ്യങ്ങളായും ഉണ്ടായിരിക്കും.',
          ),
          _NoticeSection(
            title: 'പുതിയ കോഴ്സ് രജിസ്ട്രേഷൻ',
            text:
            'ഈ ടേമിൽ പരീക്ഷ എഴുതാൻ ആഗ്രഹിക്കുന്ന പുതുതായി കോഴ്സിൽ ചേരുന്നവർ 2026 ഡിസംബർ 22-ന് മുമ്പായി രജിസ്ട്രേഷൻ നടപടികൾ പൂർത്തീകരിക്കണം.',
          ),
          _NoticeSection(
            title: 'അപേക്ഷാ തീയതികൾ',
            text:
            'ഫൈൻ കൂടാതെ: 08-12-2026 (ചൊവ്വ)\n₹100 ഫൈനോടുകൂടി: 22-12-2026 (ചൊവ്വ)\nഈ തീയതികൾക്ക് ശേഷം അപേക്ഷകൾ ഈ ടേമിലെ പരീക്ഷയ്ക്ക് അനുവദിക്കുന്നതല്ല.',
          ),
          _NoticeSection(
            title: 'പരീക്ഷാ ഫീസ്',
            text:
            'ഒന്നാം സെമസ്റ്റർ: ₹100\n'
                'രണ്ടാം സെമസ്റ്റർ: ₹200\n'
                'മൂന്നാം സെമസ്റ്റർ: ₹300\n'
                'നാലാം സെമസ്റ്റർ: ₹400\n'
                'അഞ്ചാം സെമസ്റ്റർ: ₹500\n'
                'ആറാം സെമസ്റ്റർ: ₹600\n\n'
                '24/10/2026 മുതൽ നിർദ്ദിഷ്ട ലിങ്കിൽ 1, 2, 3, 4, 5, 6 സെമസ്റ്ററുകളിലെ Regular / Supplementary / Improvement പരീക്ഷകൾക്കായി അപേക്ഷ സമർപ്പിക്കാം.',
          ),
          _NoticeSection(
            title: 'അറിയിപ്പ്',
            text:
            'പരീക്ഷാ ഫലം പ്രഖ്യാപിച്ച് 15 ദിവസത്തിനകം സർട്ടിഫിക്കറ്റിനുള്ള അപേക്ഷ നൽകണം. തുടർന്ന് വരുന്ന അപേക്ഷകൾക്ക് ഫൈൻ ഈടാക്കുന്നതാണ്.\n\n'
                'കൂടുതൽ വിവരങ്ങൾക്ക്: +91 81130 12960',
          ),
          const SizedBox(height: 18),
          const Text(
            'EXAM FEE PAYMENT / EXAM APPLICATION',
            style: TextStyle(
              color: navy,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'താഴെയുള്ള Google Form-ൽ നിങ്ങളുടെ വിവരങ്ങൾ പൂരിപ്പിച്ച് Submit ചെയ്യുക.',
            style: TextStyle(color: Color(0xFF647789), height: 1.4),
          ),
          const SizedBox(height: 12),
          const GoogleFormEmbed(url: formUrl),
        ],
      ),
    );
  }
}

class _NoticeSection extends StatelessWidget {
  const _NoticeSection({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE0EDF1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: ExamFeePaymentScreen.navy,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            style: const TextStyle(
              color: Color(0xFF42566A),
              height: 1.55,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
