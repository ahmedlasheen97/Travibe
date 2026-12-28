import 'package:flutter/material.dart';
import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/widgets/error_retry_view.dart';
import 'package:travibe/features/profilesetup/data/reference_item.dart';
import 'package:travibe/l10n/l10n.dart';

/// Loading spinner, or Retry when the server returned no options. A failed
/// load shows nothing here: [ProfileSetupScreen] raises the shared error
/// toast with Refresh instead (a device-cached catalog is used when offline).
class CatalogStatusView extends StatelessWidget {
  const CatalogStatusView({
    super.key,
    required this.catalog,
    required this.onRetry,
  });
  final ReferenceCatalog catalog;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => switch (catalog.status) {
    CatalogStatus.loading => const Padding(
      padding: EdgeInsets.all(24),
      child: Center(child: AppSpinner(large: true)),
    ),
    CatalogStatus.failure => const SizedBox.shrink(),
    CatalogStatus.loaded when catalog.items.isEmpty => ErrorRetryView(
      message: context.l10n.noOptionsAvailableRightNow,
      onRetry: onRetry,
    ),
    CatalogStatus.loaded => const SizedBox.shrink(),
  };
}
