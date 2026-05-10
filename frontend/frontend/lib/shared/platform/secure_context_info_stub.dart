import 'secure_context_info.dart';

SecureContextInfo getSecureContextInfo() {
  // Non-web platforms are not constrained by the browser secure-context rules.
  return const SecureContextInfo(isSecureContext: true);
}
