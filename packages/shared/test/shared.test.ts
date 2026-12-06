import { describe, expect, it } from 'vitest';
import {
  MAX_DISTANCE_KM,
  POINTS_CATALOG,
  STARTING_POINTS,
  canAfford,
  canTransition,
  clampRadiusKm,
  distanceKm,
  formatApproxDistance,
  getItemType,
  isWithinRadius,
  pickAutoRadius,
  monthlyTopUp,
  listingBonus,
  creditableAmount,
  MAX_BALANCE,
  pointsAreHeld,
} from '../src';

describe('points catalog', () => {
  it('has unique ids and positive integer points', () => {
    const ids = POINTS_CATALOG.map((t) => t.id);
    expect(new Set(ids).size).toBe(ids.length);
    for (const t of POINTS_CATALOG) {
      expect(Number.isInteger(t.points)).toBe(true);
      expect(t.points).toBeGreaterThan(0);
    }
  });

  it('matches the spec examples', () => {
    expect(getItemType('screwdriver')?.points).toBe(3);
    expect(getItemType('drill')?.points).toBe(6);
  });

  it('lets a new user afford a drill but not a trailer', () => {
    expect(STARTING_POINTS).toBe(10);
    expect(canAfford(STARTING_POINTS, 6)).toBe(true);
    expect(canAfford(STARTING_POINTS, 20)).toBe(false);
    expect(canAfford(STARTING_POINTS, 0)).toBe(false);
  });
});

describe('geo', () => {
  it('computes short neighborhood distances', () => {
    // Stockholm: Slussen to Medborgarplatsen is roughly 0.9 km
    const km = distanceKm({ lat: 59.3195, lng: 18.0719 }, { lat: 59.3141, lng: 18.0735 });
    expect(km).toBeGreaterThan(0.5);
    expect(km).toBeLessThan(1);
  });

  it('never allows a radius above the max', () => {
    expect(clampRadiusKm(50)).toBe(MAX_DISTANCE_KM);
    expect(clampRadiusKm(-1)).toBe(MAX_DISTANCE_KM);
    expect(clampRadiusKm(1.5)).toBe(1.5);
  });

  it('includes points just inside and on the limit, excludes just outside', () => {
    const center = { lat: 59.3293, lng: 18.0686 };
    // Move due north: 1 km is 1/111.195 degrees of latitude on a 6371 km sphere.
    const north = (km: number) => ({
      lat: center.lat + (km / (Math.PI * 6371)) * 180,
      lng: center.lng,
    });
    const max = MAX_DISTANCE_KM;
    expect(isWithinRadius(center, north(max - 0.01))).toBe(true);
    expect(isWithinRadius(center, north(max))).toBe(true);
    expect(isWithinRadius(center, north(max + 0.01))).toBe(false);
    expect(isWithinRadius(center, north(max + 0.01), 50)).toBe(false);
    expect(isWithinRadius(center, north(5.01), 5)).toBe(false);
  });

  it('picks the smallest radius with at least 20 items', () => {
    expect(
      pickAutoRadius(
        new Map([
          [0.5, 3],
          [1, 12],
          [2, 25],
          [5, 80],
        ]),
      ),
    ).toBe(2);
    expect(pickAutoRadius(new Map([[0.5, 40]]))).toBe(0.5);
    expect(pickAutoRadius(new Map([[10, 4]]))).toBe(MAX_DISTANCE_KM);
  });

  it('formats approximate distances', () => {
    expect(formatApproxDistance(0.04)).toBe('~100 m');
    expect(formatApproxDistance(0.62)).toBe('~600 m');
    expect(formatApproxDistance(2.3)).toBe('~2,5 km');
  });
});

describe('loan lifecycle', () => {
  it('only allows valid transitions', () => {
    expect(canTransition('requested', 'accepted')).toBe(true);
    expect(canTransition('accepted', 'returned')).toBe(false);
    expect(canTransition('returned', 'requested')).toBe(false);
    expect(canTransition('on_loan', 'return_pending')).toBe(true);
    expect(canTransition('disputed', 'lost')).toBe(true);
    expect(canTransition('requested', 'expired')).toBe(true);
  });

  it('holds points from acceptance until payout', () => {
    expect(pointsAreHeld('requested')).toBe(false);
    expect(pointsAreHeld('return_pending')).toBe(true);
    expect(pointsAreHeld('returned')).toBe(false);
  });
});

describe('catalog file', () => {
  it('prices every type per loan with unique slugs across categories', async () => {
    const { ITEM_CATEGORIES } = await import('../src');
    const slugs = ITEM_CATEGORIES.map((c) => c.slug);
    expect(new Set(slugs).size).toBe(slugs.length);
    expect(ITEM_CATEGORIES.every((c) => c.types.length > 0)).toBe(true);
  });
});

describe('economy', () => {
  it('tops up to 6 by at most 3 per month', () => {
    expect(monthlyTopUp(0)).toBe(3);
    expect(monthlyTopUp(4)).toBe(2);
    expect(monthlyTopUp(6)).toBe(0);
    expect(monthlyTopUp(50)).toBe(0);
  });

  it('pays +3 for each of the first 3 listings only', () => {
    expect([1, 2, 3, 4].map(listingBonus)).toEqual([3, 3, 3, 0]);
  });

  it('never credits above the 100-point cap', () => {
    expect(MAX_BALANCE).toBe(100);
    expect(creditableAmount(95, 8)).toBe(5);
    expect(creditableAmount(100, 8)).toBe(0);
    expect(creditableAmount(10, 6)).toBe(6);
  });
});
