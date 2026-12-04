/**
 * App data layer. Screens call these functions (or the hooks in
 * src/hooks/useApi.ts); they never talk to Supabase tables directly.
 * All business rules live in the database (supabase/README.md).
 */
export * from './auth';
export * from './catalog';
export * from './errors';
export * from './listings';
export * from './loans';
export * from './points';
export * from './profile';
export * from './wanted';
