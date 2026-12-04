/**
 * Suggested point prices per loan (not per day), by item type.
 * The owner picks the closest type when creating a listing; bigger or pricier
 * items cost more. Keep in sync with the seed data in supabase/ if it is mirrored there.
 */
export const ITEM_CATEGORIES = [
  'tools',
  'garden',
  'furniture',
  'kitchen',
  'sports',
  'kids',
  'electronics',
  'vehicles',
  'other',
] as const;
export type ItemCategory = (typeof ITEM_CATEGORIES)[number];

export interface ItemType {
  id: string;
  category: ItemCategory;
  nameSv: string;
  nameEn: string;
  points: number;
}

export const POINTS_CATALOG: readonly ItemType[] = [
  { id: 'screwdriver', category: 'tools', nameSv: 'Skruvmejsel', nameEn: 'Screwdriver', points: 3 },
  { id: 'hammer', category: 'tools', nameSv: 'Hammare', nameEn: 'Hammer', points: 3 },
  { id: 'drill', category: 'tools', nameSv: 'Borrmaskin', nameEn: 'Drill', points: 6 },
  { id: 'saw', category: 'tools', nameSv: 'Såg', nameEn: 'Saw', points: 5 },
  { id: 'ladder', category: 'tools', nameSv: 'Stege', nameEn: 'Ladder', points: 8 },
  {
    id: 'pressure-washer',
    category: 'tools',
    nameSv: 'Högtryckstvätt',
    nameEn: 'Pressure washer',
    points: 10,
  },
  {
    id: 'lawn-mower',
    category: 'garden',
    nameSv: 'Gräsklippare',
    nameEn: 'Lawn mower',
    points: 10,
  },
  {
    id: 'hedge-trimmer',
    category: 'garden',
    nameSv: 'Häcksax',
    nameEn: 'Hedge trimmer',
    points: 7,
  },
  { id: 'wheelbarrow', category: 'garden', nameSv: 'Skottkärra', nameEn: 'Wheelbarrow', points: 5 },
  {
    id: 'folding-chair',
    category: 'furniture',
    nameSv: 'Klappstol',
    nameEn: 'Folding chair',
    points: 2,
  },
  {
    id: 'folding-table',
    category: 'furniture',
    nameSv: 'Klaffbord',
    nameEn: 'Folding table',
    points: 4,
  },
  {
    id: 'party-tent',
    category: 'furniture',
    nameSv: 'Partytält',
    nameEn: 'Party tent',
    points: 12,
  },
  { id: 'mixer', category: 'kitchen', nameSv: 'Elvisp', nameEn: 'Hand mixer', points: 3 },
  {
    id: 'waffle-iron',
    category: 'kitchen',
    nameSv: 'Våffeljärn',
    nameEn: 'Waffle iron',
    points: 3,
  },
  { id: 'bike', category: 'sports', nameSv: 'Cykel', nameEn: 'Bicycle', points: 8 },
  { id: 'skis', category: 'sports', nameSv: 'Skidor', nameEn: 'Skis', points: 8 },
  { id: 'stroller', category: 'kids', nameSv: 'Barnvagn', nameEn: 'Stroller', points: 8 },
  { id: 'projector', category: 'electronics', nameSv: 'Projektor', nameEn: 'Projector', points: 8 },
  { id: 'trailer', category: 'vehicles', nameSv: 'Släpvagn', nameEn: 'Trailer', points: 20 },
  {
    id: 'other-small',
    category: 'other',
    nameSv: 'Övrigt, litet',
    nameEn: 'Other, small',
    points: 2,
  },
  {
    id: 'other-medium',
    category: 'other',
    nameSv: 'Övrigt, mellan',
    nameEn: 'Other, medium',
    points: 5,
  },
  {
    id: 'other-large',
    category: 'other',
    nameSv: 'Övrigt, stort',
    nameEn: 'Other, large',
    points: 10,
  },
];

export function getItemType(id: string): ItemType | undefined {
  return POINTS_CATALOG.find((t) => t.id === id);
}

export function canAfford(balance: number, cost: number): boolean {
  return Number.isInteger(cost) && cost > 0 && balance >= cost;
}
