import 'dart:async';

import 'package:carpooling/services/places_service.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:carpooling/widgets/app_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PlacesAutocompleteField extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final Color? fillColor;
  final Color? borderColor;
  final double? borderRadius;
  final List<TextInputFormatter>? inputFormatters;

  /// Google Places `types` parameter.
  /// - `establishment` is a good fit for schools
  /// - `geocode` is a good fit for addresses
  /// - `null` returns addresses and establishments
  final String? types;

  /// Google Places `components` parameter, e.g. `country:tr`
  final String? components;

  /// Called when the user picks a suggestion. Coordinates are fetched first.
  final ValueChanged<SelectedPlace?>? onPlaceSelected;

  /// Called on every text change (e.g. to clear stale coordinates).
  final ValueChanged<String>? onTextChanged;

  const PlacesAutocompleteField({
    super.key,
    required this.controller,
    required this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.fillColor,
    this.borderColor,
    this.borderRadius,
    this.inputFormatters,
    this.types = 'establishment',
    this.components = 'country:tr',
    this.onPlaceSelected,
    this.onTextChanged,
  });

  @override
  State<PlacesAutocompleteField> createState() => _PlacesAutocompleteFieldState();
}

class _PlacesAutocompleteFieldState extends State<PlacesAutocompleteField> {
  Timer? _debounce;
  final FocusNode _focusNode = FocusNode();
  bool _isLoading = false;
  List<PlaceSuggestion> _items = const [];
  String _lastQuery = '';
  bool _hasSearched = false;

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
          _hasSearched = false;
        });
        return;
      }

      if (!mounted) return;
      setState(() {
        _isLoading = true;
        _hasSearched = true;
      });

      final results = await PlacesService.search(
        query,
        types: widget.types,
        components: widget.components,
      );

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _items = results;
      });
    });
  }

  Future<void> _select(PlaceSuggestion item) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _items = const [];
      _isLoading = true;
    });

    SelectedPlace? place;
    if (widget.onPlaceSelected != null) {
      place = await PlacesService.getPlaceDetails(item.placeId);
    }

    if (!mounted) return;

    widget.controller.text = place?.address ?? item.description;
    setState(() => _isLoading = false);
    widget.onPlaceSelected?.call(place);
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
          onChanged: _onChanged,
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
                          style: AppTextStyles.school.copyWith(color: const Color(0xFF4A5565)),
                        ),
                      ],
                    ),
                  )
                : (_items.isEmpty
                    ? Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                        child: Text(
                          'No results',
                          style: AppTextStyles.school.copyWith(
                            color: const Color(0xFF4A5565),
                          ),
                        ),
                      )
                    : ListView.separated(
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
                              padding: EdgeInsets.symmetric(
                                horizontal: 14.w,
                                vertical: 12.h,
                              ),
                              child: Text(
                                item.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.school
                                    .copyWith(color: const Color(0xFF111827)),
                              ),
                            ),
                          );
                        },
                      )),
          ),
          ),
        ],
      ],
    );
  }
}

