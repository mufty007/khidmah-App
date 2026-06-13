import 'package:flutter/material.dart';
import 'package:khidmah/core/theme/khidmah_typography.dart';

class KhidmahSectionHeader extends StatelessWidget {
  const KhidmahSectionHeader({
    super.key,
    this.title,
    this.subtitle,
    this.trailing,
  });

  /// Omit when the shell [AppBar] already shows this page title.
  final String? title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    if (title == null && subtitle == null && trailing == null) {
      return const SizedBox.shrink();
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null)
                Text(title!, style: KhidmahTypography.display()),
              if (subtitle != null) ...[
                if (title != null) const SizedBox(height: 4),
                Text(subtitle!, style: KhidmahTypography.subtitle()),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}
