import 'dart:async';
import 'package:carpooling/core/address_geocoding_helper.dart';
import 'package:carpooling/core/app_settings.dart';
import 'package:carpooling/core/current_location_helper.dart';
import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../services/places_service.dart';
import '../../widgets/app_buttons.dart';

class PlacePickerMapScreen extends StatefulWidget {
  final String title;
  final String? initialQuery;
  final double? initialLat;
  final double? initialLng;

  const PlacePickerMapScreen({
    super.key,
    required this.title,
    this.initialQuery,
    this.initialLat,
    this.initialLng,
  });

  @override
  State<PlacePickerMapScreen> createState() => _PlacePickerMapScreenState();
}

class _PlacePickerMapScreenState extends State<PlacePickerMapScreen> {
  final _searchCtrl = TextEditingController();
  GoogleMapController? _mapController;

  List<PlaceSuggestion> _suggestions = [];
  List<SelectedPlace> _geocodeSuggestions = [];
  SelectedPlace? _selected;
  LatLng? _markerPosition;
  bool _loading = false;
  bool _showSuggestions = false;
  Timer? _debounce;

  static const _defaultPosition = LatLng(41.0082, 28.9784); // Istanbul fallback

  LatLng _cameraTarget = _defaultPosition;

  @override
  void initState() {
    super.initState();
    _searchCtrl.text = widget.initialQuery ?? '';
    _searchCtrl.addListener(() => setState(() {}));

    if (widget.initialLat != null && widget.initialLng != null) {
      _markerPosition = LatLng(widget.initialLat!, widget.initialLng!);
      _cameraTarget = _markerPosition!;
      _selected = SelectedPlace(
        address: widget.initialQuery ?? '',
        latitude: widget.initialLat!,
        longitude: widget.initialLng!,
      );
    } else {
      _cameraTarget = _defaultPosition;
      _tryCenterOnCurrentLocation();
    }
  }

  Future<void> _tryCenterOnCurrentLocation() async {
    final location = await CurrentLocationHelper.getCurrentAddress();
    if (!mounted || location == null) return;

    final lat = location['latitude'];
    final lng = location['longitude'];
    if (lat is! num || lng is! num) return;

    final latLng = LatLng(lat.toDouble(), lng.toDouble());
    setState(() => _cameraTarget = latLng);

    final controller = _mapController;
    if (controller != null) {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(latLng, 15),
      );
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;

      final query = value.trim();
      if (query.length < 2) {
        setState(() {
          _suggestions = [];
          _showSuggestions = false;
        });
        return;
      }

      setState(() => _loading = true);
      final results = await PlacesService.search(
        query,
        types: 'geocode',
        language: PlacesService.mapsLanguage,
      );

      if (!mounted || _searchCtrl.text.trim() != query) return;

      if (results.isNotEmpty) {
        setState(() {
          _suggestions = results;
          _geocodeSuggestions = [];
          _showSuggestions = true;
          _loading = false;
        });
        return;
      }

      List<SelectedPlace> geocodeResults = [];
      if (query.length >= 3) {
        geocodeResults = await AddressGeocodingHelper.searchList(
          query,
          preferTurkey: false,
        );
      }

      if (!mounted || _searchCtrl.text.trim() != query) return;
      setState(() {
        _suggestions = [];
        _geocodeSuggestions = geocodeResults;
        _showSuggestions = true;
        _loading = false;
      });
    });
  }

  Future<void> _submitSearch([String? value]) async {
    final query = (value ?? _searchCtrl.text).trim();
    if (query.length < 2) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _showSuggestions = false;
    });

    final results = await PlacesService.search(
      query,
      types: 'geocode',
      language: PlacesService.mapsLanguage,
    );

    if (!mounted) return;

    if (results.isNotEmpty) {
      await _selectSuggestion(results.first);
      return;
    }

    await _applyAddressFromGeocoding(query);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _applyAddressFromGeocoding(String query) async {
    final place = await AddressGeocodingHelper.resolve(
      query,
      preferTurkey: false,
    );
    if (!mounted) return;

    if (place == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.couldNotGetAddress)),
      );
      return;
    }

    await _applySelectedPlace(place);
  }

  void _clearSearch() {
    _searchCtrl.clear();
    setState(() {
      _suggestions = [];
      _geocodeSuggestions = [];
      _showSuggestions = false;
    });
  }

  Future<void> _selectSuggestion(PlaceSuggestion item) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _showSuggestions = false;
    });

    final place = await PlacesService.getPlaceDetails(item.placeId);
    if (!mounted) {
      return;
    }

    if (place == null) {
      await _applyAddressFromGeocoding(item.description);
      if (mounted) setState(() => _loading = false);
      return;
    }

    await _applySelectedPlace(place);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _onMapTap(LatLng position) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _showSuggestions = false;
    });

    try {
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      final p = placemarks.isNotEmpty ? placemarks.first : null;
      final addressParts = <String>[
        if (p?.street?.isNotEmpty == true) p!.street!,
        if (p?.subLocality?.isNotEmpty == true) p!.subLocality!,
        if (p?.locality?.isNotEmpty == true) p!.locality!,
        if (p?.country?.isNotEmpty == true) p!.country!,
      ];

      final place = SelectedPlace(
        address: addressParts.isNotEmpty
            ? addressParts.join(', ')
            : '${position.latitude}, ${position.longitude}',
        latitude: position.latitude,
        longitude: position.longitude,
        addressLine2: p?.subThoroughfare,
        city: p?.locality,
        state: p?.administrativeArea,
        country: p?.country,
        zipCode: p?.postalCode,
      );

      await _applySelectedPlace(place);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.couldNotGetAddress),
          ),
        );
      }
    }

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _applySelectedPlace(SelectedPlace place) async {
    final latLng = LatLng(place.latitude, place.longitude);

    setState(() {
      _selected = place;
      _markerPosition = latLng;
      _searchCtrl.text = place.address;
      _showSuggestions = false;
    });

    final controller = _mapController;
    if (controller != null) {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(latLng, 16),
      );
    }
  }

  void _confirm() {
    if (_selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.pleaseSelectLocation),
        ),
      );
      return;
    }
    Navigator.pop(context, _selected);
  }

  @override
  Widget build(BuildContext context) {
    final initialCamera = CameraPosition(
      target: _markerPosition ?? _cameraTarget,
      zoom: _markerPosition != null ? 15 : 12,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, style: AppTextStyles.heading),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: GoogleMap(
              initialCameraPosition: initialCamera,
              mapType: AppSettings.instance.googleMapType,
              onMapCreated: (controller) {
                _mapController = controller;
                if (_markerPosition == null &&
                    _cameraTarget != _defaultPosition) {
                  controller.animateCamera(
                    CameraUpdate.newLatLngZoom(_cameraTarget, 15),
                  );
                }
              },
              onTap: _onMapTap,
              myLocationEnabled: true,
              myLocationButtonEnabled: true,
              zoomControlsEnabled: false,
              markers: _markerPosition == null
                  ? {}
                  : {
                      Marker(
                        markerId: const MarkerId('selected'),
                        position: _markerPosition!,
                      ),
                    },
            ),
          ),

          // Search bar
          Positioned(
            top: 12.h,
            left: 16.w,
            right: 16.w,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(12.r),
              child: TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: context.l10n.searchAddressHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_searchCtrl.text.trim().length >= 2)
                        IconButton(
                          icon: const Icon(Icons.search),
                          onPressed: () => _submitSearch(),
                        ),
                      if (_searchCtrl.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: _clearSearch,
                        ),
                    ],
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 14.h),
                ),
                textInputAction: TextInputAction.search,
                onChanged: _onSearchChanged,
                onSubmitted: _submitSearch,
                onTap: () => setState(() => _showSuggestions = true),
              ),
            ),
          ),

          if (_showSuggestions &&
              !_loading &&
              _suggestions.isEmpty &&
              _geocodeSuggestions.isEmpty &&
              _searchCtrl.text.trim().length >= 2)
            Positioned(
              top: 68.h,
              left: 16.w,
              right: 16.w,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(12.r),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                  child: Text(
                    _searchCtrl.text.trim().length < 3
                        ? 'Keep typing to search'
                        : 'No results',
                    style: AppTextStyles.school.copyWith(
                      color: const Color(0xFF4A5565),
                    ),
                  ),
                ),
              ),
            ),

          if (_showSuggestions && !_loading && _geocodeSuggestions.isNotEmpty)
            Positioned(
              top: 68.h,
              left: 16.w,
              right: 16.w,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(12.r),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: 260.h),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _geocodeSuggestions.length.clamp(0, 6),
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final place = _geocodeSuggestions[i];
                      return ListTile(
                        leading: const Icon(Icons.location_on_outlined),
                        title: Text(
                          place.address,
                          style: AppTextStyles.school,
                        ),
                        onTap: () => _applySelectedPlace(place),
                      );
                    },
                  ),
                ),
              ),
            ),

          // Suggestions
          if (_showSuggestions && _suggestions.isNotEmpty)
            Positioned(
              top: 68.h,
              left: 16.w,
              right: 16.w,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(12.r),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: 220.h),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _suggestions.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final item = _suggestions[i];
                      return ListTile(
                        leading: const Icon(Icons.location_on_outlined),
                        title: Text(
                          item.description,
                          style: AppTextStyles.school,
                        ),
                        onTap: () => _selectSuggestion(item),
                      );
                    },
                  ),
                ),
              ),
            ),

          // Bottom confirm
          Positioned(
            left: 16.w,
            right: 16.w,
            bottom: 24.h,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_selected != null)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12.w),
                    margin: EdgeInsets.only(bottom: 10.h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Text(
                      _selected!.address,
                      style: AppTextStyles.school,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                PrimaryButton(
                  text: context.l10n.confirmLocation,
                  onPressed: _confirm,
                ),
              ],
            ),
          ),

          if (_loading)
            Container(
              color: Colors.black.withValues(alpha: 0.08),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}