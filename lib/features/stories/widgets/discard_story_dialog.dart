import 'package:flutter/widgets.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:travibe/l10n/l10n.dart';

/// Same glass confirmation as discarding a failed post upload.
Future<bool> showDiscardStoryDialog(BuildContext context) =>
    showGlassConfirmDialog(
      context,
      title: context.l10n.discardStory,
      message: context.l10n.storyWontPosted,
      confirmLabel: context.l10n.commonDiscard,
    );
