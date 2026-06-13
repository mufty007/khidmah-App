import 'package:khidmah/core/config/env.dart';

/// Resolves organization logos and other media to a loadable HTTPS URL.
String? resolveMediaUrl(String? url) {
  if (url == null) return null;
  final trimmed = url.trim();
  if (trimmed.isEmpty) return null;
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }

  if (!Env.isConfigured) return trimmed;

  final base = Env.supabaseUrl.replaceAll(RegExp(r'/$'), '');
  if (trimmed.startsWith('/storage/')) {
    return '$base$trimmed';
  }
  if (trimmed.startsWith('storage/')) {
    return '$base/$trimmed';
  }

  // Supabase public bucket path (e.g. org-logos/{orgId}/file.png)
  return '$base/storage/v1/object/public/$trimmed';
}
