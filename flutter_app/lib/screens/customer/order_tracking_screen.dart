import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/status_badge.dart';

const String _purpleMapStyle = '[{"elementType":"geometry","stylers":[{"color":"#1e1050"}]},{"elementType":"labels.text.fill","stylers":[{"color":"#9b88cc"}]},{"elementType":"labels.text.stroke","stylers":[{"color":"#1a0d45"}]},{"featureType":"road","elementType":"geometry","stylers":[{"color":"#3d2490"}]},{"featureType":"water","elementType":"geometry","stylers":[{"color":"#2d1b6e"}]},{"featureType":"poi","elementType":"geometry","stylers":[{"color":"#261770"}]}]';
class OrderTrackingScreen extends StatefulWidget {
  final String orderId;
  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  Order? _order;
  LatLng? _driverLocation;
  GoogleMapController? _mapController;
  Timer? _locationTimer;
  bool _isLoading = true;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _loadOrder() async {
    try {
      final order = await ApiService.getOrder(widget.orderId);
      setState(() {
        _order = order;
        _isLoading = false;
      });
      _updateMapMarkers();
      _startLocationPolling();
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _startLocationPolling() {
    if (_order == null || !_order!.isActive) return;

    _locationTimer = Timer.periodic(
      const Duration(seconds: AppConstants.locationUpdateIntervalSeconds),
      (_) async {
        // Refresh order and driver location
        try {
          final order = await ApiService.getOrder(widget.orderId);
          final location = await ApiService.getOrderLocation(widget.orderId);
          if (mounted) {
            setState(() => _order = order);
            if (location != null) {
              final lat = location['coordinates']['lat'].toDouble();
              final lng = location['coordinates']['lng'].toDouble();
              setState(() => _driverLocation = LatLng(lat, lng));
              _updateMapMarkers();
            }
          }
        } catch (_) {}
      },
    );
  }

  void _updateMapMarkers() {
    if (_order == null) return;
    final markers = <Marker>{};

    // Pickup marker
    markers.add(Marker(
      markerId: const MarkerId('pickup'),
      position: LatLng(_order!.pickupAddress.lat, _order!.pickupAddress.lng),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
      infoWindow: InfoWindow(title: 'Pickup', snippet: _order!.pickupAddress.displayAddress),
    ));

    // Dropoff marker
    markers.add(Marker(
      markerId: const MarkerId('dropoff'),
      position: LatLng(_order!.dropoffAddress.lat, _order!.dropoffAddress.lng),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      infoWindow: InfoWindow(title: 'Dropoff', snippet: _order!.dropoffAddress.displayAddress),
    ));

    // Driver marker (if available)
    if (_driverLocation != null) {
      markers.add(Marker(
        markerId: const MarkerId('driver'),
        position: _driverLocation!,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        infoWindow: const InfoWindow(title: 'Driver'),
      ));
    }

    // Route polyline (simplified — in prod use Directions API)
    final polylines = <Polyline>{};
    if (_driverLocation != null) {
      polylines.add(Polyline(
        polylineId: const PolylineId('route'),
        points: [
          _driverLocation!,
          LatLng(_order!.dropoffAddress.lat, _order!.dropoffAddress.lng),
        ],
        color: AppColors.green,
        width: 4,
        patterns: [PatternItem.dash(20), PatternItem.gap(8)],
      ));
    }

    setState(() {
      _markers
        ..clear()
        ..addAll(markers);
      _polylines
        ..clear()
        ..addAll(polylines);
    });
  }

  Future<void> _callDriver() async {
    if (_order == null || !_order!.isCallingAllowed) return;
    // In production, you'd call the driver's number via the backend proxy
    final uri = Uri.parse('tel:${_order!.receiverContact}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.green)),
      );
    }

    if (_order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Order not found')),
      );
    }

    final initialCameraPosition = CameraPosition(
      target: LatLng(_order!.pickupAddress.lat, _order!.pickupAddress.lng),
      zoom: 13,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Map takes full height
          GoogleMap(
            initialCameraPosition: initialCameraPosition,
            markers: _markers,
            polylines: _polylines,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapType: MapType.normal,
            onMapCreated: (controller) {
              _mapController = controller;
              controller.setMapStyle(_purpleMapStyle);
            },
          ),

          // Back button
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(Icons.arrow_back, size: 20),
              ),
            ),
          ),

          // Bottom info panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _BottomPanel(
              order: _order!,
              onCall: _order!.isCallingAllowed ? _callDriver : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomPanel extends StatelessWidget {
  final Order order;
  final VoidCallback? onCall;

  const _BottomPanel({required this.order, this.onCall});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).padding.bottom + 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              StatusBadge(status: order.status),
              if (order.etaMinutes != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.greenBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.schedule, size: 14, color: AppColors.green),
                      const SizedBox(width: 4),
                      Text(
                        '${order.etaMinutes} min ETA',
                        style: const TextStyle(
                          color: AppColors.green,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            AppConstants.statusDescriptions[order.status] ?? '',
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.textSubtle,
            ),
          ),
          const SizedBox(height: 16),
          _AddressRow(
            icon: Icons.trip_origin,
            color: AppColors.green,
            label: 'From',
            address: order.pickupAddress.displayAddress,
          ),
          const SizedBox(height: 10),
          _AddressRow(
            icon: Icons.location_on,
            color: AppColors.error,
            label: 'To',
            address: order.dropoffAddress.displayAddress,
          ),
          const SizedBox(height: 16),
          // Receiver info
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.mapDark,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.accentPurple,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Center(
                    child: Icon(Icons.person, color: AppColors.textPrimary, size: 18),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.receiverName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        order.receiverContact,
                        style: const TextStyle(
                          color: AppColors.textSubtle,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onCall != null)
                  GestureDetector(
                    onTap: onCall,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.greenBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.phone, color: AppColors.textPrimary, size: 18),
                    ),
                  )
                else if (order.status == 'pending' || order.status == 'assigned')
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.mapDark,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: const Text(
                      'Call available during delivery',
                      style: TextStyle(fontSize: 11, color: AppColors.textSubtle),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AddressRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String address;

  const _AddressRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.address,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: AppColors.textSubtle),
              ),
              Text(
                address,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
