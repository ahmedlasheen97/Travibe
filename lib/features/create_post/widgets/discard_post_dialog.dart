import 'package:flutter/widgets.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:travibe/l10n/l10n.dart';

Future<bool> showDiscardPostDialog(BuildContext context) =>
    showGlassConfirmDialog(
      context,
      title: context.l10n.discardPost,
      message: context.l10n.postWontSaved,
      confirmLabel: context.l10n.commonDiscard,
    );
