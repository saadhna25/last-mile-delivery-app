import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../services/location_service.dart';
import '../../utils/constants.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/order_card.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  List<Order> _availableOrders = [];
  Order? _activeOrder;
  DriverProfile? _driverProfile;
  bool _isLoading = true;
  bool _isToggling = false;
  Timer? _refreshTimer;
  final _locationService = LocationService();

  @override
  void initState() {
    super.initState();
    _load();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _load());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _locationService.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final profile = await ApiService.getDriverProfile();
      final active = await ApiService.getDriverActiveOrder();
      List<Order> available = [];
      if (active == null) {
        final all = await ApiService.getOrders();
        available = all.where((o) => o.isPending).toList();
      }
      if (mounted) {
        setState(() {
          _driverProfile = profile;
          _activeOrder = active;
          _availableOrders = available;
          _isLoading = false;
        });
        // Start location broadcasting if there's an active order
        if (active != null && _driverProfile!.isAvailable == false) {
          _locationService.startLocationBroadcast(active.id);
        }
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleAvailability() async {
    if (_driverProfile == null || _isToggling) return;
    setState(() => _isToggling = true);
    try {
      await ApiService.toggleAvailability(!_driverProfile!.isAvailable);
      await _load();
    } catch (e) {
      _showSnack('Failed to update availability');
    } finally {
      if (mounted) setState(() => _isToggling = false);
    }
  }

  Future<void> _acceptOrder(String orderId) async {
    try {
      await ApiService.updateOrderStatus(orderId, 'assigned');
      _locationService.startLocationBroadcast(orderId);
      await _load();
      _showSnack('Mission accepted!');
    } catch (e) {
      _showSnack('Failed to accept order');
    }
  }

  Future<void> _updateStatus(String orderId, String newStatus) async {
    try {
      await ApiService.updateOrderStatus(orderId, newStatus);
      if (newStatus == 'delivered') {
        _locationService.stopLocationBroadcast();
      }
      await _load();
      _showSnack(AppConstants.statusLabels[newStatus] ?? newStatus);
    } catch (e) {
      _showSnack('Failed to update status');
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  String? _nextStatus(String current) {
    const map = {
      'assigned': 'pickedUp',
      'pickedUp': 'inTransit',
      'inTransit': 'delivered',
    };
    return map[current];
  }

  String? _nextStatusLabel(String current) {
    const map = {
      'assigned': 'Mark as Picked Up',
      'pickedUp': 'Mark In Transit',
      'inTransit': 'Mark Delivered',
    };
    return map[current];
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          color: AppColors.green,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Hi, ${user?.name.split(' ')[0] ?? ''} 🚴',
                                    style: const TextStyle(fontSize: 13, color: AppColors.textSubtle)),
                                const SizedBox(height: 2),
                                const Text('Driver Dashboard',
                                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
                              ],
                            ),
                          ),
                          // Availability toggle
                          if (_driverProfile != null)
                            GestureDetector(
                              onTap: _activeOrder == null ? _toggleAvailability : null,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: _driverProfile!.isAvailable ? AppColors.deliveredBg : AppColors.mapDark,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: _driverProfile!.isAvailable ? AppColors.delivered : AppColors.cardBorder,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 8, height: 8,
                                      decoration: BoxDecoration(
                                        color: _driverProfile!.isAvailable ? AppColors.delivered : AppColors.textSubtle,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _driverProfile!.isAvailable ? 'Online' : 'Offline',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: _driverProfile!.isAvailable ? AppColors.delivered : AppColors.textSubtle,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
              if (_isLoading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator(color: AppColors.green)),
                )
              else ...[
                // Active order
                if (_activeOrder != null) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                      child: _ActiveMissionCard(
                        order: _activeOrder!,
                        nextStatusLabel: _nextStatusLabel(_activeOrder!.status),
                        onUpdateStatus: () {
                          final next = _nextStatus(_activeOrder!.status);
                          if (next != null) _updateStatus(_activeOrder!.id, next);
                        },
                      ),
                    ),
                  ),
                ],
                // Available orders
                if (_activeOrder == null && _availableOrders.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                      child: Row(
                        children: [
                          const Text('Available Missions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: AppColors.greenBg, borderRadius: BorderRadius.circular(6)),
                            child: Text('${_availableOrders.length}',
                                style: const TextStyle(color: AppColors.green, fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: _AvailableOrderCard(
                          order: _availableOrders[i],
                          onAccept: () => _acceptOrder(_availableOrders[i].id),
                        ),
                      ),
                      childCount: _availableOrders.length,
                    ),
                  ),
                ],
                if (_activeOrder == null && _availableOrders.isEmpty)
                  SliverFillRemaining(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('🛵', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 16),
                        const Text('No available missions right now',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Text(_driverProfile?.isAvailable ?? false
                            ? 'New orders will appear here'
                            : 'Go online to see available orders',
                            style: const TextStyle(fontSize: 14, color: AppColors.textSubtle)),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveMissionCard extends StatelessWidget {
  final Order order;
  final String? nextStatusLabel;
  final VoidCallback onUpdateStatus;

  const _ActiveMissionCard({
    required this.order,
    required this.nextStatusLabel,
    required this.onUpdateStatus,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.accentPurple,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Active Mission', style: TextStyle(color: Colors.white70, fontSize: 12)),
              StatusBadge(status: order.status, isDark: true),
            ],
          ),
          const SizedBox(height: 12),
          Text(order.itemDescription, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 16),
              maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 14),
          _DarkAddressRow(icon: Icons.trip_origin, label: order.pickupAddress.displayAddress),
          const SizedBox(height: 6),
          _DarkAddressRow(icon: Icons.location_on, label: order.dropoffAddress.displayAddress),
          const SizedBox(height: 8),
          _DarkAddressRow(icon: Icons.person, label: '${order.receiverName} · ${order.receiverContact}'),
          if (order.etaMinutes != null) ...[
            const SizedBox(height: 8),
            _DarkAddressRow(icon: Icons.schedule, label: 'ETA: ${order.etaMinutes} min'),
          ],
          if (nextStatusLabel != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onUpdateStatus,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.green,
                  foregroundColor: AppColors.textPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  minimumSize: const Size(double.infinity, 46),
                ),
                child: Text(nextStatusLabel!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DarkAddressRow extends StatelessWidget {
  final IconData icon;
  final String label;
  const _DarkAddressRow({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: Colors.white38),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13),
              maxLines: 2, overflow: TextOverflow.ellipsis)),
        ],
      );
}

class _AvailableOrderCard extends StatelessWidget {
  final Order order;
  final VoidCallback onAccept;

  const _AvailableOrderCard({required this.order, required this.onAccept});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(order.itemDescription, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.trip_origin, size: 14, color: AppColors.green),
              const SizedBox(width: 6),
              Expanded(child: Text(order.pickupAddress.displayAddress,
                  style: const TextStyle(fontSize: 13, color: AppColors.textSubtle))),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on, size: 14, color: AppColors.error),
              const SizedBox(width: 6),
              Expanded(child: Text(order.dropoffAddress.displayAddress,
                  style: const TextStyle(fontSize: 13, color: AppColors.textSubtle))),
            ],
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: onAccept,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 44),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Accept Mission'),
          ),
        ],
      ),
    );
  }
}
