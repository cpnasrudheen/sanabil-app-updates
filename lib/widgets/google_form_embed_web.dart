import 'dart:html' as html;
import 'dart:ui_web' as ui;

import 'package:flutter/widgets.dart';

final Set<String> _registeredViewTypes = {};

Widget buildGoogleFormEmbed(String url) {
  final viewType = 'google-form-${url.hashCode}';

  if (_registeredViewTypes.add(viewType)) {
    ui.platformViewRegistry.registerViewFactory(
      viewType,
          (int viewId) {
        final iframe = html.IFrameElement()
          ..src = url
          ..style.border = 'none'
          ..style.width = '100%'
          ..style.height = '100%'
          ..allow = 'camera; microphone; geolocation'
          ..setAttribute('loading', 'lazy');

        return iframe;
      },
    );
  }

  return SizedBox(
    height: 900,
    child: HtmlElementView(
      viewType: viewType,
    ),
  );
}