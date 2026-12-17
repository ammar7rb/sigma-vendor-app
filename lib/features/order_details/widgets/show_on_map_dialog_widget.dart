import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/features/order/domain/models/order_model.dart';
import 'package:sixvalley_vendor_app/features/order_details/controllers/order_details_controller.dart';
import 'package:sixvalley_vendor_app/utill/dimensions.dart';

class ShowOnMapDialogWidget extends StatelessWidget {
  final BillingAddressData? billingAddressData;
  const ShowOnMapDialogWidget({super.key, required this.billingAddressData});

  @override
  Widget build(BuildContext context) {
    final lat = double.tryParse(billingAddressData?.latitude ?? '');
    final lng = double.tryParse(billingAddressData?.longitude ?? '');
    if (lat == null || lng == null || !lat.isFinite || !lng.isFinite) {
      return const Dialog(
        child: SizedBox(
          height: 140,
          child: Center(
            child: Icon(Icons.location_off_outlined, size: 40),
          ),
        ),
      );
    }
    return Consumer<OrderDetailsController>(
        builder: (context, resProvider, child) {
      Set<Marker> markers = resProvider.markers;
      return Dialog(
        child: SizedBox(
            height: 300,
            width: MediaQuery.of(context).size.width,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
              child: GoogleMap(
                mapType: MapType.normal,
                initialCameraPosition: CameraPosition(
                  target: LatLng(lat, lng),
                  zoom: 15,
                ),
                markers: markers,
                zoomControlsEnabled: false,
                compassEnabled: false,
                indoorViewEnabled: true,
                mapToolbarEnabled: false,
              ),
            )),
      );
    });
  }
}
