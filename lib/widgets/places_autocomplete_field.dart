import 'dart:async';

import 'package:carpooling/core/address_geocoding_helper.dart';
import 'package:carpooling/services/places_service.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:carpooling/widgets/app_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Controls what kind of suggestions the field returns.
enum PlacesSearchMode {
  /// Streets, cities, areas — geocode suggestions + address fallback.
  address,

  /// Schools — dedicated `/google-map/school/autocomplete` endpoint.
  school,
}

class PlacesAutocompleteField extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final Color? fillColor;
  final Color? borderColor;
  final double? borderRadius;
  final List<TextInputFormatter>? inputFormatters;

  /// Defaults to [PlacesSearchMode.address].
  final PlacesSearchMode mode;

  /// Override Google Places `types` (usually leave null and use [mode]).
  final String? types;

  /// Optional country filter, e.g. `country:tr`. Null = worldwide.
  final String? components;

  /// Called when the user picks a suggestion. Coordinates are fetched first.
  final ValueChanged<SelectedPlace?>? onPlaceSelected;

  /// Called on every text change (e.g. to clear stale coordinates).
  final ValueChanged<String>? onTextChanged;

  const PlacesAutocompleteField({
    super.key,
    required this.controller,
    required this.hintText,
    this.mode = PlacesSearchMode.address,
    this.prefixIcon,
    this.suffixIcon,
    this.fillColor,
    this.borderColor,
    this.borderRadius,
    this.inputFormatters,
    this.types,
    this.components,
    this.onPlaceSelected,
    this.onTextChanged,
  });

  @override
  State<PlacesAutocompleteField> createState() => _PlacesAutocompleteFieldState();
}

class _PlacesAutocompleteFieldState extends State<PlacesAutocompleteField> {
  static const _minGeocodeLength = 3;

  Timer? _debounce;
  final FocusNode _focusNode = FocusNode();
  bool _isLoading = false;
  List<PlaceSuggestion> _items = const [];
  List<SelectedPlace> _geocodeItems = const [];
  String _lastQuery = '';
  bool _hasSearched = false;
  String _sessionToken = PlacesService.newSessionToken();

  bool get _isAddressMode => widget.mode == PlacesSearchMode.address;

  /// Docs: geocode for address; school mode uses dedicated school endpoint.
  String? get _placesTypes =>
      widget.types ?? (_isAddressMode ? 'geocode' : null);

  String? get _components =>
      widget.components ?? PlacesService.defaultComponents;

  void _rotateSessionToken() {
    _sessionToken = PlacesService.newSessionToken();
  }

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        _debounce?.cancel();
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _items = const [];
          _geocodeItems = const [];
          _hasSearched = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    widget.onTextChanged?.call(value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      final query = value.trim();
      _lastQuery = query;
      if (query.length < 2) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _items = const [];
          _geocodeItems = const [];
          _hasSearched = false;
        });
        return;
      }

      if (!mounted) return;
      setState(() {
        _isLoading = true;
        _hasSearched = true;
        _geocodeItems = const [];
      });

      final List<PlaceSuggestion> results;
      if (_isAddressMode) {
        results = await PlacesService.search(
          query,
          types: _placesTypes,
          components: _components,
          language: PlacesService.mapsLanguage,
          sessionToken: _sessionToken,
        );
      } else {
        // Dedicated backend school autocomplete endpoint.
        results = await PlacesService.searchSchools(
          query,
          language: PlacesService.mapsLanguage,
          sessionToken: _sessionToken,
        );
      }

      if (!mounted || _lastQuery != query) return;

      if (results.isNotEmpty) {
        setState(() {
          _isLoading = false;
          _items = results;
          _geocodeItems = const [];
        });
        return;
      }

      if (_isAddressMode && query.length >= _minGeocodeLength) {
        final places = await AddressGeocodingHelper.searchList(
          query,
          preferTurkey: _components?.contains('country:tr') == true,
        );
        if (!mounted || _lastQuery != query) return;
        setState(() {
          _isLoading = false;
          _items = const [];
          _geocodeItems = places;
        });
        return;
      }

      setState(() {
        _isLoading = false;
        _items = const [];
        _geocodeItems = const [];
      });
    });
  }

  void _applyPlace(SelectedPlace place) {
    FocusScope.of(context).unfocus();
    widget.controller.text = place.address;
    setState(() {
      _items = const [];
      _geocodeItems = const [];
      _isLoading = false;
    });
    _rotateSessionToken();
    widget.onPlaceSelected?.call(place);
  }

  Future<void> _resolveFromGeocoding(String query) async {
    if (!_isAddressMode || query.trim().length < 2) return;

    setState(() {
      _items = const [];
      _geocodeItems = const [];
      _isLoading = true;
    });

    final places = await AddressGeocodingHelper.searchList(
      query,
      preferTurkey: _components?.contains('country:tr') == true,
      maxResults: 1,
    );

    if (!mounted) return;

    if (places.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }

    _applyPlace(places.first);
  }

  Future<void> _select(PlaceSuggestion item) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _items = const [];
      _geocodeItems = const [];
      _isLoading = true;
    });

    // School mode: suggestion text is enough (name field).
    if (!_isAddressMode) {
      widget.controller.text = item.description;
      setState(() => _isLoading = false);
      _rotateSessionToken();
      widget.onPlaceSelected?.call(null);
      return;
    }

    // Address mode: resolve lat/lng via Place Details (docs).
    SelectedPlace? place;
    place = await PlacesService.getPlaceDetails(
      item.placeId,
      sessionToken: _sessionToken,
    );
    place ??= await AddressGeocodingHelper.resolve(item.description);

    if (!mounted) return;

    widget.controller.text = place?.address ?? item.description;
    setState(() => _isLoading = false);
    _rotateSessionToken();
    widget.onPlaceSelected?.call(place);
  }

  Widget _buildSuggestionList() {
    if (_items.isNotEmpty) {
      return ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _items.length.clamp(0, 6),
        separatorBuilder: (_, __) => const Divider(
          height: 1,
          thickness: 1,
          color: Color(0xFFF3F4F6),
        ),
        itemBuilder: (context, i) {
          final item = _items[i];
          return InkWell(
            onTap: () => _select(item),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              child: Row(
                children: [
                  Icon(
                    _isAddressMode
                        ? Icons.location_on_outlined
                        : Icons.school_outlined,
                    color: const Color(0xFF007A55),
                    size: 20,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.school.copyWith(
                            color: const Color(0xFF111827),
                          ),
                        ),
                        if (item.subtitle != null &&
                            item.subtitle!.trim().isNotEmpty) ...[
                          SizedBox(height: 2.h),
                          Text(
                            item.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.school.copyWith(
                              color: const Color(0xFF6A7282),
                              fontSize: 12.sp,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    if (_geocodeItems.isNotEmpty) {
      return ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _geocodeItems.length.clamp(0, 6),
        separatorBuilder: (_, __) => const Divider(
          height: 1,
          thickness: 1,
          color: Color(0xFFF3F4F6),
        ),
        itemBuilder: (context, i) {
          final place = _geocodeItems[i];
          return InkWell(
            onTap: () => _applyPlace(place),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: Color(0xFF007A55),
                    size: 20,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      place.address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.school.copyWith(
                        color: const Color(0xFF111827),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    return _buildEmptyResults();
  }

  Widget _buildEmptyResults() {
    if (_lastQuery.length < 2) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Text(
          'Keep typing to search',
          style: AppTextStyles.school.copyWith(color: const Color(0xFF4A5565)),
        ),
      );
    }

    if (_isAddressMode && _lastQuery.length < _minGeocodeLength) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Text(
          'Keep typing to search',
          style: AppTextStyles.school.copyWith(color: const Color(0xFF4A5565)),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Text(
        _isAddressMode ? 'No address results' : 'No school results',
        style: AppTextStyles.school.copyWith(color: const Color(0xFF4A5565)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showResultsBox =
        _focusNode.hasFocus && (_isLoading || (_hasSearched && _lastQuery.length >= 2));

    return Column(
      children: [
        AppTextField(
          controller: widget.controller,
          focusNode: _focusNode,
          hintText: widget.hintText,
          fillColor: widget.fillColor,
          borderColor: widget.borderColor,
          borderRadius: widget.borderRadius,
          inputFormatters: widget.inputFormatters,
          prefixIcon: widget.prefixIcon,
          suffixIcon: widget.suffixIcon,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
          onSubmitted: _isAddressMode ? _resolveFromGeocoding : null,
        ),
        if (showResultsBox) ...[
          SizedBox(height: 6.h),
          SizedBox(
            width: double.infinity,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular((widget.borderRadius ?? 14).r),
                border: Border.all(color: widget.borderColor ?? const Color(0xFFD1D5DC)),
                boxShadow: AppColors.softCardShadow,
              ),
              child: _isLoading
                  ? Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 16.w,
                            height: 16.w,
                            child: const CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 10.w),
                          Text(
                            'Searching...',
                            style: AppTextStyles.school.copyWith(
                              color: const Color(0xFF4A5565),
                            ),
                          ),
                        ],
                      ),
                    )
                  : _buildSuggestionList(),
            ),
          ),
        ],
      ],
    );
  }
}
