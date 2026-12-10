import 'package:flutter/material.dart';

import '../providers/listing_provider.dart';
import 'empty_state.dart';

/// Shows a loading spinner, an error with "Try again", or [child]
/// depending on [status]. Used by every screen that loads listings.
/// The empty case is handled by each screen with [EmptyState].
class LoadStateView extends StatelessWidget {
  const LoadStateView({
    super.key,
    required this.status,
    required this.child,
    this.errorMessage,
    this.onRetry,
  });

  final LoadStatus status;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case LoadStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case LoadStatus.error:
        return EmptyState(
          icon: Icons.cloud_off,
          title: 'Something went wrong',
          message: errorMessage ?? 'Could not load data.',
          actionLabel: onRetry == null ? null : 'Try again',
          onAction: onRetry,
        );
      case LoadStatus.ready:
        return child;
    }
  }
}
