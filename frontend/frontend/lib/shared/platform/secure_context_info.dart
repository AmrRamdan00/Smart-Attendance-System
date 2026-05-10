import 'secure_context_info_stub.dart'
    if (dart.library.html) 'secure_context_info_web.dart';

class SecureContextInfo {
  const SecureContextInfo({
    required this.isSecureContext,
    this.origin,
    this.protocol,
    this.hostname,
  });

  final bool isSecureContext;
  final String? origin;
  final String? protocol;
  final String? hostname;

  static SecureContextInfo current() => getSecureContextInfo();
}
