import 'package:flutter_test/flutter_test.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/enum/auction_status.dart';
import 'package:sixvalley_vendor_app/features/auction/domain/models/auction_filter_model.dart';

void main() {
  group('AuctionTabFilterConfig', () {
    test('forTab returns the expected flag matrix for every known tab', () {
      const expected = <int, List<bool>>{
        // status, duration, endingTime, auctionStatus, sorting, claim, disburse, brand, category
        0: [true, true, true, true, true, false, false, true, true],
        1: [true, true, false, false, false, false, false, true, true],
        2: [true, false, true, false, true, false, false, true, true],
        3: [false, false, false, false, false, true, false, true, true],
        4: [false, false, false, false, false, false, true, true, true],
        5: [false, false, false, false, false, false, false, true, true],
        6: [false, false, false, false, false, false, false, true, true],
        7: [false, false, false, false, false, false, false, true, true],
        8: [false, false, false, false, true, false, false, true, true],
        -1: [false, false, false, false, false, false, false, true, true],
        9: [false, false, false, false, false, false, false, true, true],
        99: [false, false, false, false, false, false, false, true, true],
      };

      expected.forEach((tab, flags) {
        final config = AuctionTabFilterConfig.forTab(tab);
        expect(config.showStatus, flags[0], reason: 'tab $tab showStatus');
        expect(config.showAuctionDuration, flags[1],
            reason: 'tab $tab showAuctionDuration');
        expect(config.showEndingTime, flags[2], reason: 'tab $tab showEndingTime');
        expect(config.showAuctionStatus, flags[3],
            reason: 'tab $tab showAuctionStatus');
        expect(config.showSorting, flags[4], reason: 'tab $tab showSorting');
        expect(config.showClaimStatus, flags[5], reason: 'tab $tab showClaimStatus');
        expect(config.showDisbursement, flags[6],
            reason: 'tab $tab showDisbursement');
        expect(config.showBrand, flags[7], reason: 'tab $tab showBrand');
        expect(config.showCategory, flags[8], reason: 'tab $tab showCategory');
      });
    });

    test('hasAdvancedFilters is true only for tabs with an advanced section', () {
      expect(const AuctionTabFilterConfig().hasAdvancedFilters, isFalse);
      const advancedTabs = {0, 1, 2, 3, 4, 8};
      for (var tab = -1; tab <= 10; tab++) {
        expect(
          AuctionTabFilterConfig.forTab(tab).hasAdvancedFilters,
          advancedTabs.contains(tab),
          reason: 'tab $tab',
        );
      }
    });
  });

  group('AuctionFilterParams', () {
    test('defaults have no active filters and produce empty query params', () {
      const params = AuctionFilterParams();
      expect(params.activeCount, 0);
      expect(params.toQueryParams(), isEmpty);
      for (var tab = 0; tab <= 9; tab++) {
        expect(params.activeCountForTab(tab), 0, reason: 'tab $tab');
      }
    });

    test('toQueryParams serializes every filter field', () {
      final params = AuctionFilterParams(
        search: 'watch',
        approvalStatus: ApprovalStatus.pending,
        selectedAuctionStatuses: {
          AuctionStatus.live,
          AuctionStatus.upcoming,
        },
        durationFilter: DurationFilter.thisWeek,
        from: DateTime(2026, 1, 2, 13, 45),
        to: DateTime(2026, 2, 3),
        sortBy: SortBy.latest,
        auctionClaimStatus: AuctionClaimStatus.noBidsYet,
        activeStatuses: {ActiveStatus.active, ActiveStatus.inactive},
        endingTime: const AuctionEndingTimeFilter(
          unit: EndingTimeUnit.hour,
          min: 1,
          max: 5,
        ),
        claimDuration: const AuctionEndingTimeFilter(
          unit: EndingTimeUnit.day,
          min: 0,
          max: 7,
        ),
        selectedBrandIds: {3, 1},
        selectedCategoryIds: {7},
        disbursement: {Disbursement.adminWillPay},
      );

      expect(params.toQueryParams(), {
        'search': 'watch',
        'approval_status': 'pending',
        'auction_status': ['live', 'upcoming'],
        'auction_duration': 'this_week',
        'start_date': '2026-01-02',
        'end_date': '2026-02-03',
        'sort_by': 'latest',
        'auction_claim_status': 'no_bids_yet',
        'auction_active_status': [1, 0],
        'disbursement': 'admin_will_pay',
        'brand_ids': [3, 1],
        'category_ids': [7],
        'ending_duration_unit': 'hour',
        'ending_duration_min': 1,
        'ending_duration_max': 5,
        'claim_duration_unit': 'day',
        'claim_duration_min': 0,
        'claim_duration_max': 7,
      });
    });

    test('toQueryParams omits blank search and empty collections', () {
      const params = AuctionFilterParams(
        search: '',
        selectedAuctionStatuses: {},
        activeStatuses: {},
        selectedBrandIds: {},
        selectedCategoryIds: {},
        disbursement: {Disbursement.sellerWillPay},
      );
      expect(params.toQueryParams(), {'disbursement': 'seller_will_pay'});

      const whitespace = AuctionFilterParams(search: '  ');
      expect(whitespace.toQueryParams(), {'search': '  '});
    });

    test('toQueryParams uses the first selected disbursement', () {
      final params = AuctionFilterParams(disbursement: {
        Disbursement.sellerWillPay,
        Disbursement.adminWillPay,
      });
      expect(params.toQueryParams()['disbursement'], 'seller_will_pay');
    });

    test('activeCount counts each independent active filter', () {
      final singleFieldParams = <AuctionFilterParams>[
        const AuctionFilterParams(sortBy: SortBy.trending),
        const AuctionFilterParams(activeStatuses: {ActiveStatus.active}),
        const AuctionFilterParams(
            endingTime: AuctionEndingTimeFilter(
                unit: EndingTimeUnit.minute, min: 0, max: 10)),
        const AuctionFilterParams(
            claimDuration: AuctionEndingTimeFilter(
                unit: EndingTimeUnit.minute, min: 0, max: 10)),
        const AuctionFilterParams(durationFilter: DurationFilter.today),
        const AuctionFilterParams(selectedBrandIds: {1}),
        const AuctionFilterParams(selectedCategoryIds: {2}),
        const AuctionFilterParams(
            selectedAuctionStatuses: {AuctionStatus.live}),
        const AuctionFilterParams(auctionClaimStatus: AuctionClaimStatus.notClaimed),
        const AuctionFilterParams(disbursement: {Disbursement.adminWillPay}),
      ];
      for (final params in singleFieldParams) {
        expect(params.activeCount, 1);
      }

      final all = AuctionFilterParams(
        search: 'x',
        approvalStatus: ApprovalStatus.approved,
        from: DateTime(2026, 1, 1),
        to: DateTime(2026, 1, 31),
        sortBy: SortBy.endingSoon,
        activeStatuses: {ActiveStatus.inactive},
        endingTime: const AuctionEndingTimeFilter(
            unit: EndingTimeUnit.hour, min: 1, max: 2),
        claimDuration: const AuctionEndingTimeFilter(
            unit: EndingTimeUnit.hour, min: 1, max: 2),
        durationFilter: DurationFilter.custom,
        selectedBrandIds: {4},
        selectedCategoryIds: {8},
        selectedAuctionStatuses: {AuctionStatus.unsold},
        auctionClaimStatus: AuctionClaimStatus.noBidsYet,
        disbursement: {Disbursement.sellerWillPay},
      );
      // approvalStatus, search, from and to are not counted.
      expect(all.activeCount, 10);
    });

    test('activeCountForTab respects each tab configuration', () {
      final all = AuctionFilterParams(
        sortBy: SortBy.topBidding,
        activeStatuses: {ActiveStatus.active},
        endingTime: const AuctionEndingTimeFilter(
            unit: EndingTimeUnit.day, min: 1, max: 3),
        claimDuration: const AuctionEndingTimeFilter(
            unit: EndingTimeUnit.day, min: 1, max: 3),
        durationFilter: DurationFilter.thisYear,
        selectedBrandIds: {1},
        selectedCategoryIds: {2},
        selectedAuctionStatuses: {AuctionStatus.live},
        auctionClaimStatus: AuctionClaimStatus.notClaimed,
        disbursement: {Disbursement.adminWillPay},
      );
      expect(all.activeCountForTab(0), 7);
      expect(all.activeCountForTab(1), 4);
      expect(all.activeCountForTab(2), 5);
      expect(all.activeCountForTab(3), 4);
      expect(all.activeCountForTab(4), 3);
      expect(all.activeCountForTab(5), 2);
      expect(all.activeCountForTab(6), 2);
      expect(all.activeCountForTab(7), 2);
      expect(all.activeCountForTab(8), 3);
      expect(all.activeCountForTab(9), 2);
    });

    test('claim duration only counts when it differs from the default range', () {
      const defaultRange = AuctionEndingTimeFilter(
        unit: EndingTimeUnit.minute,
        min: 0,
        max: 60,
      );
      const defaultParams = AuctionFilterParams(claimDuration: defaultRange);
      expect(defaultParams.activeCountForTab(3), 0);
      expect(defaultParams.activeCount, 1);

      const minChanged = AuctionFilterParams(
        claimDuration: AuctionEndingTimeFilter(
          unit: EndingTimeUnit.minute,
          min: 1,
          max: 60,
        ),
      );
      expect(minChanged.activeCountForTab(3), 1);

      const maxChanged = AuctionFilterParams(
        claimDuration: AuctionEndingTimeFilter(
          unit: EndingTimeUnit.minute,
          min: 0,
          max: 30,
        ),
      );
      expect(maxChanged.activeCountForTab(3), 1);

      const otherUnitAtItsOwnMax = AuctionFilterParams(
        claimDuration: AuctionEndingTimeFilter(
          unit: EndingTimeUnit.hour,
          min: 0,
          max: 24,
        ),
      );
      expect(otherUnitAtItsOwnMax.activeCountForTab(3), 0);

      const nonDefaultOnTab0 = AuctionFilterParams(
        claimDuration: AuctionEndingTimeFilter(
          unit: EndingTimeUnit.day,
          min: 1,
          max: 2,
        ),
      );
      expect(nonDefaultOnTab0.activeCountForTab(0), 0);
    });

    test('copyWith replaces provided values and preserves the rest', () {
      final original = AuctionFilterParams(
        search: 'old',
        approvalStatus: ApprovalStatus.pending,
        selectedAuctionStatuses: const {AuctionStatus.live},
        durationFilter: DurationFilter.thisMonth,
        from: DateTime(2026, 3, 1),
        to: DateTime(2026, 3, 31),
        sortBy: SortBy.latest,
        auctionClaimStatus: AuctionClaimStatus.notClaimed,
        disbursement: const {Disbursement.adminWillPay},
        activeStatuses: const {ActiveStatus.active},
        endingTime: const AuctionEndingTimeFilter(
            unit: EndingTimeUnit.hour, min: 2, max: 6),
        claimDuration: const AuctionEndingTimeFilter(
            unit: EndingTimeUnit.day, min: 1, max: 4),
        selectedBrandIds: const {10},
        selectedCategoryIds: const {20},
      );

      final updated = original.copyWith(
        search: 'new',
        approvalStatus: ApprovalStatus.rejected,
        selectedAuctionStatuses: {AuctionStatus.upcoming},
        durationFilter: DurationFilter.today,
        from: DateTime(2026, 4, 1),
        to: DateTime(2026, 4, 30),
        sortBy: SortBy.trending,
        auctionClaimStatus: AuctionClaimStatus.noBidsYet,
        disbursement: {Disbursement.sellerWillPay},
        activeStatuses: {ActiveStatus.inactive},
        endingTime: const AuctionEndingTimeFilter(
            unit: EndingTimeUnit.day, min: 1, max: 5),
        claimDuration: const AuctionEndingTimeFilter(
            unit: EndingTimeUnit.hour, min: 1, max: 3),
        selectedBrandIds: {11},
        selectedCategoryIds: {21},
      );

      expect(updated.search, 'new');
      expect(updated.approvalStatus, ApprovalStatus.rejected);
      expect(updated.selectedAuctionStatuses, {AuctionStatus.upcoming});
      expect(updated.durationFilter, DurationFilter.today);
      expect(updated.from, DateTime(2026, 4, 1));
      expect(updated.to, DateTime(2026, 4, 30));
      expect(updated.sortBy, SortBy.trending);
      expect(updated.auctionClaimStatus, AuctionClaimStatus.noBidsYet);
      expect(updated.disbursement, {Disbursement.sellerWillPay});
      expect(updated.activeStatuses, {ActiveStatus.inactive});
      expect(updated.endingTime!.min, 1);
      expect(updated.claimDuration!.max, 3);
      expect(updated.selectedBrandIds, {11});
      expect(updated.selectedCategoryIds, {21});

      final preserved = original.copyWith(search: null, approvalStatus: null);
      expect(preserved.search, 'old');
      expect(preserved.approvalStatus, ApprovalStatus.pending);
      expect(preserved.sortBy, SortBy.latest);
      expect(preserved.selectedBrandIds, {10});
    });

    test('copyWith clear flags remove only the targeted fields', () {
      AuctionFilterParams build() => AuctionFilterParams(
            search: 'keep',
            approvalStatus: ApprovalStatus.approved,
            selectedAuctionStatuses: const {AuctionStatus.live},
            durationFilter: DurationFilter.custom,
            from: DateTime(2026, 5, 1),
            to: DateTime(2026, 5, 31),
            sortBy: SortBy.noBidsYet,
            auctionClaimStatus: AuctionClaimStatus.notClaimed,
            disbursement: const {Disbursement.adminWillPay},
            activeStatuses: const {ActiveStatus.active},
            endingTime: const AuctionEndingTimeFilter(
                unit: EndingTimeUnit.minute, min: 5, max: 20),
            claimDuration: const AuctionEndingTimeFilter(
                unit: EndingTimeUnit.minute, min: 5, max: 20),
            selectedBrandIds: const {1},
            selectedCategoryIds: const {2},
          );

      final cleared = build().copyWith(
        clearSortBy: true,
        clearEndingTime: true,
        clearClaimDuration: true,
        clearDates: true,
        clearAuctionStatus: true,
        clearDuration: true,
        clearClaimStatus: true,
        clearDisbursement: true,
      );
      expect(cleared.sortBy, isNull);
      expect(cleared.endingTime, isNull);
      expect(cleared.claimDuration, isNull);
      expect(cleared.from, isNull);
      expect(cleared.to, isNull);
      expect(cleared.selectedAuctionStatuses, isEmpty);
      expect(cleared.durationFilter, isNull);
      expect(cleared.auctionClaimStatus, isNull);
      expect(cleared.disbursement, isEmpty);
      // Unrelated values survive.
      expect(cleared.search, 'keep');
      expect(cleared.approvalStatus, ApprovalStatus.approved);
      expect(cleared.activeStatuses, {ActiveStatus.active});
      expect(cleared.selectedBrandIds, {1});
      expect(cleared.selectedCategoryIds, {2});

      final single = build().copyWith(clearSortBy: true);
      expect(single.sortBy, isNull);
      expect(single.endingTime, isNotNull);
      expect(single.claimDuration, isNotNull);
      expect(single.from, isNotNull);
      expect(single.selectedAuctionStatuses, isNotEmpty);
      expect(single.durationFilter, DurationFilter.custom);
      expect(single.auctionClaimStatus, AuctionClaimStatus.notClaimed);
      expect(single.disbursement, isNotEmpty);
    });
  });

  group('filter enums and ending-time filter', () {
    test('fromString resolves valid values and returns null for unknown ones', () {
      expect(DurationFilter.fromString('this_week'), DurationFilter.thisWeek);
      expect(DurationFilter.fromString('custom'), DurationFilter.custom);
      expect(DurationFilter.fromString('bad'), isNull);
      expect(DurationFilter.fromString(null), isNull);

      expect(ApprovalStatus.fromString('approved'), ApprovalStatus.approved);
      expect(ApprovalStatus.fromString('nope'), isNull);
      expect(ApprovalStatus.fromString(null), isNull);

      expect(SortBy.fromString('top_bidding'), SortBy.topBidding);
      expect(SortBy.fromString('latest'), SortBy.latest);
      expect(SortBy.fromString('nope'), isNull);
      expect(SortBy.fromString(null), isNull);

      expect(AuctionClaimStatus.fromString('no_bids_yet'),
          AuctionClaimStatus.noBidsYet);
      expect(AuctionClaimStatus.fromString('nope'), isNull);
      expect(AuctionClaimStatus.fromString(null), isNull);

      expect(Disbursement.fromString('seller_will_pay'),
          Disbursement.sellerWillPay);
      expect(Disbursement.fromString('nope'), isNull);
      expect(Disbursement.fromString(null), isNull);

      expect(ActiveStatus.fromString('active'), ActiveStatus.active);
      expect(ActiveStatus.fromString('inactive'), ActiveStatus.inactive);
      expect(ActiveStatus.fromString('nope'), isNull);
      expect(ActiveStatus.fromString(null), isNull);
    });

    test('translation keys match API values and active status numeric values', () {
      for (final value in DurationFilter.values) {
        expect(value.translationKey, value.value);
      }
      for (final value in ApprovalStatus.values) {
        expect(value.translationKey, value.value);
      }
      for (final value in SortBy.values) {
        expect(value.translationKey, value.value);
      }
      for (final value in AuctionClaimStatus.values) {
        expect(value.translationKey, value.value);
      }
      for (final value in Disbursement.values) {
        expect(value.translationKey, value.value);
      }
      for (final value in ActiveStatus.values) {
        expect(value.translationKey, value.value);
      }
      expect(ActiveStatus.active.numericValue, 1);
      expect(ActiveStatus.inactive.numericValue, 0);
    });

    test('EndingTimeUnit maxRange and fallback parsing', () {
      expect(EndingTimeUnit.minute.value, 'minute');
      expect(EndingTimeUnit.hour.value, 'hour');
      expect(EndingTimeUnit.day.value, 'day');
      expect(EndingTimeUnit.minute.maxRange, 60);
      expect(EndingTimeUnit.hour.maxRange, 24);
      expect(EndingTimeUnit.day.maxRange, 30);
      expect(EndingTimeUnit.minute.translationKey, 'minute');
      expect(EndingTimeUnit.fromString('minute'), EndingTimeUnit.minute);
      expect(EndingTimeUnit.fromString('day'), EndingTimeUnit.day);
      expect(EndingTimeUnit.fromString('unknown'), EndingTimeUnit.hour);
    });

    test('AuctionEndingTimeFilter query maps use ending and claim prefixes', () {
      const filter = AuctionEndingTimeFilter(
        unit: EndingTimeUnit.day,
        min: 2,
        max: 15,
      );
      expect(filter.toQueryParams(), {
        'ending_duration_unit': 'day',
        'ending_duration_min': 2,
        'ending_duration_max': 15,
      });
      expect(filter.toClaimQueryParams(), {
        'claim_duration_unit': 'day',
        'claim_duration_min': 2,
        'claim_duration_max': 15,
      });
    });
  });
}
