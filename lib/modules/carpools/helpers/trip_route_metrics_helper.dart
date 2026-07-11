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
    required LatLng? pickup,
    required LatLng? dropoff,
    DirectionsRoute? pickupToDropoffRoute,
    DirectionsRoute? vehicleToDropoffRoute,
  }) {
    double? straightLineKm(LatLng from, LatLng to) {
      final meters = Geolocator.distanceBetween(
        from.latitude,
        from.longitude,
        to.latitude,
        to.longitude,
      );
      return meters / 1000;
    }

    final plannedKm = pickupToDropoffRoute?.distanceKm ??
        (pickup != null && dropoff != null
            ? straightLineKm(pickup, dropoff)
            : null);
    final plannedMin = pickupToDropoffRoute?.durationMinutes ??
        TripLocationHelper.etaMinutes(plannedKm);

    if (vehicle == null) {
      return TripRouteMetrics(
        remainingDistanceKm: plannedKm,
        remainingEtaMinutes: plannedMin,
        plannedDistanceKm: plannedKm,
        plannedEtaMinutes: plannedMin,
      );
    }

    if (dropoff != null) {
      final legKm = vehicleToDropoffRoute?.distanceKm ??
          straightLineKm(vehicle, dropoff);
      final legMin = vehicleToDropoffRoute?.durationMinutes ??
          TripLocationHelper.etaMinutes(legKm);

      return TripRouteMetrics(
        remainingDistanceKm: legKm,
        remainingEtaMinutes: legMin,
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
