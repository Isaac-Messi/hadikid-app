import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../services/directions_service.dart';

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

  /// Live map tracking: GPS proximity decides whether pickup leg is done.
  static TripRouteMetrics forLiveTracking({
    required LatLng? vehicle,
    required LatLng? pickup,
    required LatLng? dropoff,
    DirectionsRoute? pickupToDropoffRoute,
    DirectionsRoute? vehicleToPickupRoute,
    DirectionsRoute? vehicleToDropoffRoute,
  }) {
    final plannedKm = pickupToDropoffRoute?.distanceKm;
    final plannedMin = pickupToDropoffRoute?.durationMinutes;

    if (vehicle == null) {
      return TripRouteMetrics(
        remainingDistanceKm: plannedKm,
        remainingEtaMinutes: plannedMin,
        plannedDistanceKm: plannedKm,
        plannedEtaMinutes: plannedMin,
      );
    }

    if (pickup == null || dropoff == null) {
      return TripRouteMetrics(
        plannedDistanceKm: plannedKm,
        plannedEtaMinutes: plannedMin,
      );
    }

    if (!hasReachedPickup(vehicle: vehicle, pickup: pickup)) {
      final toPickup = vehicleToPickupRoute;
      if (toPickup != null && pickupToDropoffRoute != null) {
        return TripRouteMetrics(
          remainingDistanceKm:
              toPickup.distanceKm + pickupToDropoffRoute.distanceKm,
          remainingEtaMinutes:
              toPickup.durationMinutes + pickupToDropoffRoute.durationMinutes,
          plannedDistanceKm: plannedKm,
          plannedEtaMinutes: plannedMin,
        );
      }
    } else {
      final toDropoff = vehicleToDropoffRoute;
      if (toDropoff != null) {
        return TripRouteMetrics(
          remainingDistanceKm: toDropoff.distanceKm,
          remainingEtaMinutes: toDropoff.durationMinutes,
          plannedDistanceKm: plannedKm,
          plannedEtaMinutes: plannedMin,
        );
      }
    }

    return TripRouteMetrics(
      remainingDistanceKm: plannedKm,
      remainingEtaMinutes: plannedMin,
      plannedDistanceKm: plannedKm,
      plannedEtaMinutes: plannedMin,
    );
  }

  /// Driver trip screen: remaining distance/ETA to final destination.
  ///
  /// Pickup phase here means the pickup checklist (children boarding), not
  /// driving to the pickup point — the driver is already at/near pickup.
  static TripRouteMetrics forTripInProgress({
    required LatLng? vehicle,
    required LatLng? dropoff,
    DirectionsRoute? pickupToDropoffRoute,
    DirectionsRoute? vehicleToDropoffRoute,
  }) {
    final plannedKm = pickupToDropoffRoute?.distanceKm;
    final plannedMin = pickupToDropoffRoute?.durationMinutes;

    if (vehicle == null) {
      return TripRouteMetrics(
        remainingDistanceKm: plannedKm,
        remainingEtaMinutes: plannedMin,
        plannedDistanceKm: plannedKm,
        plannedEtaMinutes: plannedMin,
      );
    }

    if (dropoff != null) {
      final leg = vehicleToDropoffRoute;
      return TripRouteMetrics(
        remainingDistanceKm: leg?.distanceKm,
        remainingEtaMinutes: leg?.durationMinutes,
        plannedDistanceKm: plannedKm,
        plannedEtaMinutes: plannedMin,
      );
    }

    return TripRouteMetrics(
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
