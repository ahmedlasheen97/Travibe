import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/core/widgets/app_refresh_scroll_view.dart';
import '../widgets/buddies_traveler_skeleton.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:flutter/material.dart';
import 'package:travibe/core/widgets/user_profile_link.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/features/block/cubit/block_cubit.dart';
import 'package:travibe/features/profilesetup/data/profile_setup_repo.dart';
import '../cubit/buddies_listing_cubit.dart';
import '../cubit/buddies_filters_cubit.dart';
import '../widgets/buddies_filter_button.dart';
import '../data/buddies_filters.dart';
import '../data/buddies_landing_data.dart';
import '../data/buddies_repo.dart';
import '../widgets/buddies_traveler_card.dart';
import 'buddies_filters_screen.dart';
import 'package:travibe/l10n/l10n.dart';

class BuddiesListingScreen extends StatelessWidget {
  const BuddiesListingScreen({
    super.key,
    required this.listing,
    this.repo,
    this.catalogRepo,
    this.onOpenTraveler,
  });
  final BuddiesListing listing;
  final BuddiesRepo? repo;
  final ProfileSetupRepo? catalogRepo;

  /// Opens a traveler's profile; defaults to [openUserProfile].
  final ValueChanged<String>? onOpenTraveler;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => BuddiesListingCubit(
      listing: listing,
      repo: repo,
      filtersStore: context.read<BuddiesFiltersCubit?>(),
    )..refresh(),
    child: _ListingView(
      listing: listing,
      catalogRepo: catalogRepo,
      onOpenTraveler: onOpenTraveler,
    ),
  );
}

class _ListingView extends StatelessWidget {
  const _ListingView({
    required this.listing,
    this.catalogRepo,
    this.onOpenTraveler,
  });
  final BuddiesListing listing;
  final ProfileSetupRepo? catalogRepo;
  final ValueChanged<String>? onOpenTraveler;

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<BuddiesListingCubit, BuddiesListingState>(
    builder: (context, state) {
      final cubit = context.read<BuddiesListingCubit>();
      final block = context.watch<BlockCubit?>();
      void open(String id) => onOpenTraveler != null
          ? onOpenTraveler!(id)
          : openUserProfile(context, id);
      Widget body(Set<String> blocked) {
        final items = state.items
            .where((item) => !blocked.contains(item.id.toString()))
            .toList();
        return Scaffold(
          backgroundColor: const Color(0xFF0A0A0A),
          appBar: AppBar(
            backgroundColor: const Color(0xFF0A0A0A),
            surfaceTintColor: Colors.transparent,
            centerTitle: true,
            toolbarHeight: (MediaQuery.textScalerOf(context).scale(24) * 2 + 20)
                .clamp(84, double.infinity),
            leadingWidth: 84,
            leading: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Center(
                child: BackButtonWidget(
                  onTap: () => Navigator.maybePop(context),
                ),
              ),
            ),
            title: Text(
              listing.title,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                decoration: TextDecoration.none,
                fontSize: 18,
                height: 24 / 18,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: AppRefreshScrollView(
              onRefresh: cubit.refresh,
              refreshing: state.loading && state.refreshing && items.isNotEmpty,
              label: context.l10n.loadingBuddies,
              key: ValueKey(state.filters),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  sliver: SliverList.list(
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: BuddiesFilterButton(
                          count: state.filters.activeCount,
                          onPressed: () async {
                            final revision =
                                PreferencesManager().sessionRevision;
                            final filters =
                                await Navigator.push<BuddiesFilters>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => BuddiesFiltersScreen(
                                      initial: state.filters,
                                      catalogRepo: catalogRepo,
                                    ),
                                  ),
                                );
                            if (context.mounted &&
                                !cubit.isClosed &&
                                filters != null &&
                                revision ==
                                    PreferencesManager().sessionRevision) {
                              cubit.apply(filters);
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (state.page?.hasCurrentCity == false)
                        Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(context.l10n.noCurrentCityAvailable),
                        ),
                      if (!state.loading &&
                          state.error == null &&
                          items.isEmpty &&
                          state.page?.hasCurrentCity != false)
                        Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(context.l10n.noTravelersFound),
                        ),
                      // Rows grow with their content, preserving chips and large text
                      // without a fixed grid aspect ratio clipping the cards.
                      if (state.loading &&
                          items.isEmpty &&
                          (state.page == null || state.refreshing))
                        const BuddiesGridSkeleton(),
                      for (var i = 0; i < items.length; i += 2)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var column = 0; column < 2; column++) ...[
                                if (column > 0) const SizedBox(width: 16),
                                Expanded(
                                  child: i + column >= items.length
                                      ? const SizedBox()
                                      : BuddiesTravelerCard(
                                          onTap: () => open(
                                            items[i + column].id.toString(),
                                          ),
                                          traveler: BuddiesTraveler(
                                            id: items[i + column].id.toString(),
                                            name: items[i + column].name,
                                            photoUrl:
                                                items[i + column].avatarUrl,
                                            destination:
                                                listing ==
                                                    BuddiesListing.interests
                                                ? null
                                                : [
                                                        items[i + column].city,
                                                        items[i + column]
                                                            .countryCode,
                                                      ]
                                                      .whereType<String>()
                                                      .where(
                                                        (value) =>
                                                            value.isNotEmpty,
                                                      )
                                                      .join(', ')
                                                      .emptyToNull,
                                            interests: items[i + column]
                                                .interests
                                                .map((item) => item.name)
                                                .toList(),
                                          ),
                                        ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      if (state.loading &&
                          state.page != null &&
                          !state.refreshing &&
                          items.isNotEmpty)
                        const BuddiesGridSkeleton(rows: 1),
                      if (state.error != null) ...[
                        Text(state.error!.message),
                        TextButton(
                          onPressed: state.loading
                              ? null
                              : () {
                                  if (state.page == null || state.refreshing) {
                                    cubit.refresh();
                                  } else {
                                    cubit.loadMore();
                                  }
                                },
                          child: Text(context.l10n.commonRetry),
                        ),
                      ] else if (!state.loading &&
                          state.page?.next != null &&
                          state.page?.hasCurrentCity != false)
                        TextButton(
                          onPressed: cubit.loadMore,
                          child: Text(context.l10n.commonLoadMore),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }

      return block == null
          ? body({})
          : BlocBuilder<BlockCubit, BlockState>(
              bloc: block,
              builder: (_, state) => body(state.blockedIds),
            );
    },
  );
}

extension on String {
  String? get emptyToNull => isEmpty ? null : this;
}
