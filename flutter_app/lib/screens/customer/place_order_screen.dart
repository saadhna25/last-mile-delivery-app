import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../services/api_service.dart';
import '../../utils/constants.dart';

class PlaceOrderScreen extends StatefulWidget {
  const PlaceOrderScreen({super.key});

  @override
  State<PlaceOrderScreen> createState() => _PlaceOrderScreenState();
}

class _PlaceOrderScreenState extends State<PlaceOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _itemDescCtrl = TextEditingController();
  final _receiverNameCtrl = TextEditingController();
  final _receiverContactCtrl = TextEditingController();

  bool _isLoading = false;
  String? _error;
  bool _success = false;

  String? _pickupAddress;
  double? _pickupLat, _pickupLng;
  String? _pickupCity, _pickupState, _pickupPostal;

  String? _dropoffAddress;
  double? _dropoffLat, _dropoffLng;
  String? _dropoffCity, _dropoffState, _dropoffPostal;

  Future<void> _selectAddress({required bool isPickup}) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _PlacesSearchSheet(),
    );
    if (result != null) {
      setState(() {
        if (isPickup) {
          _pickupAddress = result['address'];
          _pickupLat = result['lat'];
          _pickupLng = result['lng'];
          _pickupCity = result['city'];
          _pickupState = result['state'];
          _pickupPostal = result['postalCode'];
        } else {
          _dropoffAddress = result['address'];
          _dropoffLat = result['lat'];
          _dropoffLng = result['lng'];
          _dropoffCity = result['city'];
          _dropoffState = result['state'];
          _dropoffPostal = result['postalCode'];
        }
      });
    }
  }

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;
    if (_pickupAddress == null) {
      setState(() => _error = 'Please select a pickup address');
      return;
    }
    if (_dropoffAddress == null) {
      setState(() => _error = 'Please select a drop-off address');
      return;
    }
    setState(() { _isLoading = true; _error = null; });
    try {
      await ApiService.createOrder(
        pickupAddress: {
          'street': _pickupAddress!,
          'city': _pickupCity ?? 'Unknown',
          'state': _pickupState ?? 'Unknown',
          'postalCode': _pickupPostal ?? '000000',
          'lat': _pickupLat,
          'lng': _pickupLng,
          'formattedAddress': _pickupAddress!,
        },
        dropoffAddress: {
          'street': _dropoffAddress!,
          'city': _dropoffCity ?? 'Unknown',
          'state': _dropoffState ?? 'Unknown',
          'postalCode': _dropoffPostal ?? '000000',
          'lat': _dropoffLat,
          'lng': _dropoffLng,
          'formattedAddress': _dropoffAddress!,
        },
        itemDescription: _itemDescCtrl.text.trim(),
        receiverName: _receiverNameCtrl.text.trim(),
        receiverContact: _receiverContactCtrl.text.trim(),
      );
      if (mounted) {
        setState(() => _success = true);
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          setState(() {
            _success = false;
            _pickupAddress = _dropoffAddress = null;
            _pickupLat = _pickupLng = _dropoffLat = _dropoffLng = null;
            _pickupCity = _pickupState = _pickupPostal = null;
            _dropoffCity = _dropoffState = _dropoffPostal = null;
            _itemDescCtrl.clear();
            _receiverNameCtrl.clear();
            _receiverContactCtrl.clear();
          });
        }
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Failed to place order. Check your connection.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Text(text, style: const TextStyle(
          fontSize: 11, fontWeight: FontWeight.w500,
          color: AppColors.textFaded, letterSpacing: 0.07,
        )),
      );

  Widget _addressTile({
    required String label,
    required String? value,
    required Color iconColor,
    required IconData icon,
    required bool isPickup,
  }) {
    return GestureDetector(
      onTap: () => _selectAddress(isPickup: isPickup),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: value != null ? iconColor.withOpacity(0.4) : AppColors.cardBorder,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: iconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value ?? label,
                style: TextStyle(
                  fontSize: 14,
                  color: value != null ? AppColors.textPrimary : AppColors.textSubtle,
                  fontWeight: value != null ? FontWeight.w500 : FontWeight.w400,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textFaded, size: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('New Order'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_success)
                  Container(
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: AppColors.greenBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.greenBorder),
                    ),
                    child: Row(children: const [
                      Icon(Icons.check_circle, color: AppColors.green, size: 20),
                      SizedBox(width: 10),
                      Text('Order placed successfully!',
                          style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w600)),
                    ]),
                  ),

                _sectionLabel('PICKUP LOCATION'),
                _addressTile(
                  label: 'Search pickup address...',
                  value: _pickupAddress,
                  iconColor: AppColors.green,
                  icon: Icons.trip_origin,
                  isPickup: true,
                ),
                const SizedBox(height: 16),

                _sectionLabel('DROP-OFF LOCATION'),
                _addressTile(
                  label: 'Search drop-off address...',
                  value: _dropoffAddress,
                  iconColor: AppColors.error,
                  icon: Icons.location_on,
                  isPickup: false,
                ),
                const SizedBox(height: 20),

                _sectionLabel('PACKAGE DETAILS'),
                TextFormField(
                  controller: _itemDescCtrl,
                  maxLines: 3,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    hintText: 'Describe the item(s) being delivered...',
                  ),
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 20),

                _sectionLabel('RECEIVER DETAILS'),
                TextFormField(
                  controller: _receiverNameCtrl,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    hintText: 'Receiver full name',
                    prefixIcon: Icon(Icons.person_outline, size: 20),
                  ),
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _receiverContactCtrl,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    hintText: 'Receiver phone number',
                    prefixIcon: Icon(Icons.phone_outlined, size: 20),
                  ),
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),

                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.error.withOpacity(0.3)),
                      ),
                      child: Text(_error!,
                          style: const TextStyle(color: AppColors.error, fontSize: 13)),
                    ),
                  ),

                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: _isLoading ? null : _placeOrder,
                  child: _isLoading
                      ? const SizedBox(height: 20, width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textPrimary))
                      : const Text('Place Order'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlacesSearchSheet extends StatefulWidget {
  const _PlacesSearchSheet();

  @override
  State<_PlacesSearchSheet> createState() => _PlacesSearchSheetState();
}

class _PlacesSearchSheetState extends State<_PlacesSearchSheet> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _predictions = [];
  Timer? _debounce;
  bool _searching = false;
  static const _apiKey = 'AIzaSyC-z-uV3rDo2xJMzNzp6FhtIJaQHrsip7E';
  static const _sessionToken = 'swiftdrop-session-001';

  @override
  void dispose() {
    _searchCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearch(String query) {
    _debounce?.cancel();
    if (query.isEmpty) {
      setState(() => _predictions = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () => _fetchPredictions(query));
  }

  Future<void> _fetchPredictions(String query) async {
    setState(() => _searching = true);
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json'
        '?input=${Uri.encodeComponent(query)}'
        '&components=country:in'
        '&key=$_apiKey'
        '&sessiontoken=$_sessionToken',
      );
      final response = await http.get(url);
      final data = json.decode(response.body);
      if (data['status'] == 'OK' && mounted) {
        setState(() {
          _predictions = List<Map<String, dynamic>>.from(data['predictions']);
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _searching = false);
  }

  Future<void> _selectPlace(Map<String, dynamic> prediction) async {
    final placeId = prediction['place_id'];
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/details/json'
        '?place_id=$placeId'
        '&fields=geometry,formatted_address,address_components'
        '&key=$_apiKey'
        '&sessiontoken=$_sessionToken',
      );
      final response = await http.get(url);
      final data = json.decode(response.body);
      if (data['status'] == 'OK' && mounted) {
        final location = data['result']['geometry']['location'];
        final address = data['result']['formatted_address'];
        final components = data['result']['address_components'] as List;

        String city = '';
        String state = '';
        String postalCode = '';

        for (final c in components) {
          final types = List<String>.from(c['types']);
          if (types.contains('locality')) city = c['long_name'];
          if (types.contains('administrative_area_level_1')) state = c['long_name'];
          if (types.contains('postal_code')) postalCode = c['long_name'];
        }

        Navigator.pop(context, {
          'address': address,
          'lat': location['lat'],
          'lng': location['lng'],
          'city': city,
          'state': state,
          'postalCode': postalCode,
        });
      }
    } catch (_) {
      Navigator.pop(context, {
        'address': prediction['description'],
        'lat': 17.3850, 'lng': 78.4867,
        'city': '', 'state': '', 'postalCode': '',
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 36, height: 4,
            decoration: BoxDecoration(
              color: AppColors.cardBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.lavender.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 12),
                    child: Icon(Icons.search, color: AppColors.accentPurple, size: 20),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      autofocus: true,
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 15),
                      decoration: const InputDecoration(
                        hintText: 'Search for a location...',
                        hintStyle: TextStyle(color: AppColors.textSubtle),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      ),
                      onChanged: _onSearch,
                    ),
                  ),
                  if (_searching)
                    const Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: SizedBox(
                        width: 16, height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.accentPurple),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _predictions.isEmpty
                ? Center(
                    child: Text(
                      _searchCtrl.text.isEmpty
                          ? 'Start typing to search'
                          : 'No results found',
                      style: const TextStyle(color: AppColors.textFaded, fontSize: 14),
                    ),
                  )
                : ListView.builder(
                    itemCount: _predictions.length,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemBuilder: (_, i) {
                      final p = _predictions[i];
                      final main = p['structured_formatting']?['main_text'] ?? p['description'];
                      final secondary = p['structured_formatting']?['secondary_text'] ?? '';
                      return GestureDetector(
                        onTap: () => _selectPlace(p),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.cardBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36, height: 36,
                                decoration: BoxDecoration(
                                  color: AppColors.buttonPurple,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.location_on,
                                    color: AppColors.textMuted, size: 18),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(main,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 14,
                                        )),
                                    if (secondary.isNotEmpty)
                                      Text(secondary,
                                          style: const TextStyle(
                                            color: AppColors.textSubtle,
                                            fontSize: 12,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}