import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../services/directions_service.dart';
import 'trip_location_helper.dart';

/// Remaining / planned distance and ETA for active carpool trips.
class TripRouteMetrics {
  const TripRouteMetrics({
    this.remainingDistanceKm,
    this.remainingEtaMinutes,
    this.plannedDistanceKm,
    this.plannedEtaMinutes,
  });

  final double? remainingDistanceKm;
  final int? remainingEtaMinutes;
  final double? plannedDistanceKm;
  final int? plannedEtaMinutes;

  double? get displayDistanceKm => remainingDistanceKm ?? plannedDistanceKm;

  int? get displayEtaMinutes => remainingEtaMinutes ?? plannedEtaMinutes;
}

abstract final class TripRouteMetricsHelper {
  static const pickupReachedMeters = 150.0;

  /// Ignore GPS that is nowhere near the trip (emulator default / wrong region).
  /// e.g. Mountain View device location vs Dhaka pickup → ~12,000 km.
  static const maxVehicleAwayFromTripKm = 80.0;

  static bool hasReachedPickup({
    required LatLng? vehicle,
    required LatLng? pickup,
  }) {
    if (vehicle == null || pickup == null) return false;

    final meters = Geolocator.distanceBetween(
      vehicle.latitude,
      vehicle.longitude,
      pickup.latitude,
      pickup.longitude,
    );
    return meters <= pickupReachedMeters;
  }

  static double _straightLineKm(LatLng from, LatLng to) {
    final meters = Geolocator.distanceBetween(
      from.latitude,
      from.longitude,
      to.latitude,
      to.longitude,
    );
    return meters / 1000;
  }

  /// True when the device is near pickup or dropoff (same city / corridor).
  static bool isVehicleNearTrip({
    required LatLng vehicle,
    LatLng? pickup,
    LatLng? dropoff,
  }) {
    double? nearestKm;
    void consider(LatLng? point) {
      if (point == null) return;
      final km = _straightLineKm(vehicle, point);
      nearestKm = nearestKm == null || km < nearestKm! ? km : nearestKm;
    }

    consider(pickup);
    consider(dropoff);
    if (nearestKm == null) return false;
    return nearestKm! <= maxVehicleAwayFromTripKm;
  }

  /// Live map tracking distance/ETA for members (and driver map view).
  ///
  /// Card always shows **driver current location → destination**.
  /// Map polylines may still draw pickup legs separately.
  static TripRouteMetrics forLiveTracking({
    required LatLng? vehicle,
    required LatLng? pickup,
    required LatLng? dropoff,
    DirectionsRoute? pickupToDropoffRoute,
    DirectionsRoute? vehicleToDropoffRoute,
  }) {
    return forTripInProgress(
      vehicle: vehicle,
      pickup: pickup,
      dropoff: dropoff,
      pickupToDropoffRoute: pickupToDropoffRoute,
      vehicleToDropoffRoute: vehicleToDropoffRoute,
    );
  }

  /// Driver trip screen: remaining distance/ETA to final destination.
  ///
  /// Pickup phase here means the pickup checklist (children boarding), not
  /// driving to the pickup point — the driver is already at/near pickup.
  ///
  /// If live GPS is far from the trip (wrong region / emulator), fall back to
  /// the planned pickup→dropoff route so ETA matches View on Map.
  static TripRouteMetrics forTripInProgress({
    required LatLng? vehicle,
    required LatLng? pickup,
    required LatLng? dropoff,
    DirectionsRoute? pickupToDropoffRoute,
    DirectionsRoute? vehicleToDropoffRoute,
  }) {
    final plannedKm = pickupToDropoffRoute?.distanceKm ??
        (pickup != null && dropoff != null
            ? _straightLineKm(pickup, dropoff)
            : null);
    final plannedMin = pickupToDropoffRoute?.durationMinutes ??
        TripLocationHelper.etaMinutes(plannedKm);

    final planned = TripRouteMetrics(
      remainingDistanceKm: plannedKm,
      remainingEtaMinutes: plannedMin,
      plannedDistanceKm: plannedKm,
      plannedEtaMinutes: plannedMin,
    );

    if (vehicle == null || dropoff == null) {
      return planned;
    }

    final gpsUsable = isVehicleNearTrip(
      vehicle: vehicle,
      pickup: pickup,
      dropoff: dropoff,
    );
    if (!gpsUsable) {
      return planned;
    }

    final legKm =
        vehicleToDropoffRoute?.distanceKm ?? _straightLineKm(vehicle, dropoff);
    final legMin = vehicleToDropoffRoute?.durationMinutes ??
        TripLocationHelper.etaMinutes(legKm);

    return TripRouteMetrics(
      remainingDistanceKm: legKm,
      remainingEtaMinutes: legMin,
      plannedDistanceKm: plannedKm,
      plannedEtaMinutes: plannedMin,
    );
  }

  /// Static View on Map — planned route only.
  static TripRouteMetrics forPlannedRoute(DirectionsRoute? pickupToDropoffRoute) {
    final plannedKm = pickupToDropoffRoute?.distanceKm;
    final plannedMin = pickupToDropoffRoute?.durationMinutes;

    return TripRouteMetrics(
      remainingDistanceKm: plannedKm,
      remainingEtaMinutes: plannedMin,
      plannedDistanceKm: plannedKm,
      plannedEtaMinutes: plannedMin,
    );
  }
}
