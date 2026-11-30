import 'package:flutter/material.dart';

import 'google_form_embed_stub.dart'
if (dart.library.html) 'google_form_embed_web.dart'
as platform;

class GoogleFormEmbed extends StatelessWidget {
  const GoogleFormEmbed({
    super.key,
    required this.url,
  });

  final String url;

  @override
  Widget build(BuildContext context) {
    return platform.buildGoogleFormEmbed(url);
  }
}