import { MAX_DISTANCE_KM } from './constants';

export interface LatLng {
  lat: number;
  lng: number;
}

const EARTH_RADIUS_KM = 6371;
const toRad = (deg: number) => (deg * Math.PI) / 180;

/** Great-circle distance in kilometres (haversine). */
export function distanceKm(a: LatLng, b: LatLng): number {
  const dLat = toRad(b.lat - a.lat);
  const dLng = toRad(b.lng - a.lng);
  const h =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(a.lat)) * Math.cos(toRad(b.lat)) * Math.sin(dLng / 2) ** 2;
  return 2 * EARTH_RADIUS_KM * Math.asin(Math.min(1, Math.sqrt(h)));
}

/** Clamp a user-chosen search radius to the neighbor-only maximum. */
export function clampRadiusKm(km: number): number {
  if (!Number.isFinite(km) || km <= 0) return MAX_DISTANCE_KM;
  return Math.min(km, MAX_DISTANCE_KM);
}

/** True when `point` is within `radiusKm` of `center` (inclusive), never beyond 5 km. */
export function isWithinRadius(center: LatLng, point: LatLng, radiusKm = MAX_DISTANCE_KM): boolean {
  return distanceKm(center, point) <= clampRadiusKm(radiusKm);
}

/**
 * Format a distance for display without revealing an exact address:
 * under 1 km is rounded to the nearest 100 m, otherwise to 0.5 km.
 */
export function formatApproxDistance(km: number): string {
  if (km < 1) return `~${Math.max(100, Math.round(km * 10) * 100)} m`;
  return `~${(Math.round(km * 2) / 2).toLocaleString('sv-SE')} km`;
}
