import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/org_public_url.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> openOrganizationPublicPage(
  BuildContext context, {
  required String? slug,
  required String? publicUrl,
}) async {
  final url = organizationPublicPageUrl(slug: slug, publicUrl: publicUrl);
  if (url == null) {
    if (context.mounted) context.push('/discover');
    return;
  }
  final uri = Uri.tryParse(url);
  if (uri == null || !await _openExternal(uri)) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open browser')));
    }
  }
}

/// Opens [uri] outside the app. Tries the launch directly: on Android 11+
/// `canLaunchUrl` reports false for web links unless the manifest declares
/// matching `<queries>`, even when a browser is installed.
Future<bool> _openExternal(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

String formatCertificateDate(String? iso) {
  if (iso == null) return '';
  final date = DateTime.tryParse(iso);
  if (date == null) return '';
  return DateFormat('MMM yyyy').format(date);
}

String certificateTitle(Map<String, dynamic> cert) {
  return cert['title'] as String? ??
      cert['certificate_name'] as String? ??
      'Volunteer Certificate';
}

int certificateHours(Map<String, dynamic> cert) {
  return (cert['hours_certified'] as num?)?.round() ?? 0;
}

String? certificateOrgName(Map<String, dynamic> cert) {
  final org = cert['organizations'] as Map<String, dynamic>?;
  return org?['name'] as String?;
}

String? certificatePdfUrl(Map<String, dynamic> cert) {
  return cert['pdf_url'] as String? ?? cert['share_url'] as String?;
}

String? certificateShareUrl(Map<String, dynamic> cert) {
  return cert['share_url'] as String? ?? cert['pdf_url'] as String?;
}

Future<void> launchCertificateUrl(
  BuildContext context,
  String? url, {
  required String missingMessage,
}) async {
  if (url == null || url.isEmpty) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(missingMessage)));
    }
    return;
  }
  final uri = Uri.tryParse(url);
  if (uri == null || !await _openExternal(uri)) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open link')));
    }
  }
}

TextStyle certificateSectionTitleStyle() => GoogleFonts.outfit(
  fontSize: 15,
  fontWeight: FontWeight.w700,
  color: KhidmahColors.discoverNavy,
);

TextStyle certificateMutedStyle() =>
    GoogleFonts.outfit(fontSize: 13, color: KhidmahColors.discoverTextMuted);
