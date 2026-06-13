import 'package:khidmah/core/config/env.dart';

/// Production web app base URL for org public pages (`/org/:slug`).
const String kWebAppBaseUrl = String.fromEnvironment(
  'WEB_APP_URL',
  defaultValue: 'https://khidmahapp.com',
);

String? organizationPublicPageUrl({
  String? slug,
  String? publicUrl,
}) {
  if (publicUrl != null && publicUrl.trim().isNotEmpty) {
    final t = publicUrl.trim();
    if (t.startsWith('http://') || t.startsWith('https://')) return t;
    final base = kWebAppBaseUrl.endsWith('/')
        ? kWebAppBaseUrl.substring(0, kWebAppBaseUrl.length - 1)
        : kWebAppBaseUrl;
    return t.startsWith('/') ? '$base$t' : '$base/$t';
  }
  if (slug == null || slug.trim().isEmpty) return null;
  final base = kWebAppBaseUrl.endsWith('/')
      ? kWebAppBaseUrl.substring(0, kWebAppBaseUrl.length - 1)
      : kWebAppBaseUrl;
  return '$base/org/${slug.trim()}';
}
