import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/theme/app_font.dart';
import 'package:travibe/core/widgets/sheet_handle.dart';
import 'package:travibe/features/block/cubit/block_cubit.dart';
import 'package:travibe/features/block/widgets/block_user_button.dart';
import 'package:travibe/l10n/l10n.dart';

class StoryOtherOptionsSheet extends StatelessWidget {
  const StoryOtherOptionsSheet({
    super.key,
    required this.userId,
    required this.name,
    this.blocks,
    required this.canAct,
    this.onReport,
  });
  final String userId, name;
  final BlockCubit? blocks;
  final bool Function() canAct;

  /// Report: the sheet closes, then the viewer runs the report flow.
  final VoidCallback? onReport;
  @override
  Widget build(BuildContext context) {
    Widget content(BlockState? state, BuildContext actionContext) => SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          const SheetHandle(),
          const SizedBox(height: 16),
          ListTile(
            key: const ValueKey('story-report'),
            enabled: onReport != null,
            onTap: onReport == null
                ? null
                : () {
                    if (!canAct()) return;
                    Navigator.pop(actionContext);
                    onReport!();
                  },
            leading: SvgPicture.asset(
              'assets/images/interactions/flag.svg',
              width: 24,
              height: 24,
              excludeFromSemantics: true,
            ),
            title: Text(
              context.l10n.commonReport,
              style: TextStyle(
                color: Colors.white,
                fontFamily: 'Plus Jakarta Sans',
                fontFamilyFallback: appFontFallback,
              ),
            ),
          ),
          const Divider(
            height: 1,
            indent: 24,
            endIndent: 24,
            color: Colors.white12,
          ),
          ListTile(
            key: const ValueKey('story-block-user'),
            leading: state?.pending.contains(userId) == true
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : SvgPicture.asset(
                    'assets/images/interactions/user-remove.svg',
                    width: 24,
                    height: 24,
                    excludeFromSemantics: true,
                  ),
            title: Text(
              context.l10n.blockUser,
              style: TextStyle(
                color: Colors.red,
                fontFamily: 'Plus Jakarta Sans',
                fontFamilyFallback: appFontFallback,
              ),
            ),
            enabled: blocks != null && state?.pending.contains(userId) != true,
            onTap: blocks == null || state?.pending.contains(userId) == true
                ? null
                : () async {
                    if (!canAct()) return;
                    await confirmBlockChange(
                      actionContext,
                      userId,
                      blocked: true,
                      name: name,
                    );
                    if (actionContext.mounted &&
                        blocks!.state.isBlocked(userId) &&
                        ModalRoute.of(actionContext)?.isCurrent == true) {
                      Navigator.pop(actionContext);
                    }
                  },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
    if (blocks == null) return content(null, context);
    return BlocProvider.value(
      value: blocks!,
      child: Builder(
        builder: (context) => BlocBuilder<BlockCubit, BlockState>(
          builder: (_, state) => content(state, context),
        ),
      ),
    );
  }
}
