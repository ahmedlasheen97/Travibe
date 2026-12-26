import 'package:flutter/widgets.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:travibe/l10n/l10n.dart';

Future<bool> showDiscardChangesDialogWidget(BuildContext context) =>
    showGlassConfirmDialog(
      context,
      title: context.l10n.discardChanges,
      message: context.l10n.haveUnsavedChangesSureWantLeave,
      confirmLabel: context.l10n.commonDiscard,
    );
