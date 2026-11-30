import 'package:flutter/material.dart';

Widget buildGoogleFormEmbed(String url) {
  return Container(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        const Text(
          'Registration form is available on the website.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        SelectableText(url),
      ],
    ),
  );
}