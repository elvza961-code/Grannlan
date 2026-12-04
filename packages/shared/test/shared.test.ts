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

  it('never allows a radius above 5 km', () => {
    expect(clampRadiusKm(50)).toBe(MAX_DISTANCE_KM);
    expect(clampRadiusKm(-1)).toBe(MAX_DISTANCE_KM);
    expect(clampRadiusKm(1.5)).toBe(1.5);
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
  });
});
