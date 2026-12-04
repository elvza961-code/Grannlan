import catalog from '../../../design/points-catalog.json';

/**
 * Fixed point prices per loan (not per day), by item type.
 *
 * Single source of truth: design/points-catalog.json. The SQL catalog migration is generated
 * from the same file (supabase/scripts/gen-catalog-sql.mjs), so edit the JSON, never this file.
 * The owner picks the closest type when creating a listing and the price is always the
 * catalog value: owners cannot override it.
 */
export interface LocalizedName {
  sv: string;
  en: string;
}

export interface ItemType {
  /** Unique type slug, e.g. `drill`. */
  id: string;
  category: string;
  name: LocalizedName;
  points: number;
}

export interface ItemCategory {
  slug: string;
  name: LocalizedName;
  icon: string;
  types: ItemType[];
}

export const ITEM_CATEGORIES: readonly ItemCategory[] = catalog.categories.map((c) => ({
  slug: c.slug,
  name: c.name,
  icon: c.icon,
  types: c.types.map((t) => ({ id: t.slug, category: c.slug, name: t.name, points: t.points })),
}));

export const POINTS_CATALOG: readonly ItemType[] = ITEM_CATEGORIES.flatMap((c) => c.types);

export function getItemType(id: string): ItemType | undefined {
  return POINTS_CATALOG.find((t) => t.id === id);
}

export function canAfford(balance: number, cost: number): boolean {
  return Number.isInteger(cost) && cost > 0 && balance >= cost;
}
