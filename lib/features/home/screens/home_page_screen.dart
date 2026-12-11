
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/utill/images.dart';

import 'package:sixvalley_vendor_app/features/home/widgets/seller_dashboard_overview_widget.dart';
import 'package:sixvalley_vendor_app/features/wallet/controllers/wallet_controller.dart';


class HomePageScreen extends StatefulWidget {
  final Function? callback;
  const HomePageScreen({super.key, this.callback});

  @override
  State<HomePageScreen> createState() => _HomePageScreenState();
}

class _HomePageScreenState extends State<HomePageScreen> {
  final ScrollController _scrollController = ScrollController();
  Future<void> _loadData(BuildContext context, bool reload) async {
    await Future.wait([
      Provider.of<ProfileController>(context, listen: false).getSellerInfo(),
      Provider.of<WalletController>(context, listen: false)
          .getSellerDashboardOverview(),
    ]);
  }

  @override
  void initState() {
    super.initState();
    _loadData(context, false);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          await _loadData(context, true);
        },
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverAppBar(
              pinned: true,
              floating: true,
              elevation: 0,
              toolbarHeight: 60,
              centerTitle: false,
              titleSpacing: 16,
              automaticallyImplyLeading: false,
              surfaceTintColor: Colors.transparent,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              snap: true,
              title: Builder(builder: (context) {
                final dark = Theme.of(context).brightness == Brightness.dark;
                final image = Image.asset(Images.sigmaLogoTransparent,
                    width: 100,
                    height: 40,
                    fit: BoxFit.contain,
                    alignment: AlignmentDirectional.centerStart);
                return dark
                    ? ColorFiltered(
                        colorFilter: const ColorFilter.mode(
                            Colors.white, BlendMode.srcIn),
                        child: image)
                    : image;
              }),
            ),
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  SellerDashboardOverviewWidget(
                      onOrders: () => widget.callback?.call()),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
