// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;

import 'secure_context_info.dart';

SecureContextInfo getSecureContextInfo() {
  return SecureContextInfo(
    isSecureContext: html.window.isSecureContext ?? false,
    origin: html.window.location.origin,
    protocol: html.window.location.protocol,
    hostname: html.window.location.hostname,
  );
}
