import { ApiError, toApiError } from '@/lib/api/errors';
import { nextActions, type Loan } from '@/lib/api/loans';

jest.mock('@/lib/supabase', () => ({ supabase: {} }));

const base: Loan = {
  id: 'l1',
  listing_id: 'x',
  borrower_id: 'b',
  lender_id: 'o',
  start_date: '2026-12-10',
  end_date: '2026-12-12',
  points_cost: 6,
  status: 'requested',
  message: null,
  expires_at: '2026-12-06T00:00:00Z',
  borrower_handover_at: null,
  lender_handover_at: null,
  borrower_return_at: null,
  lender_return_at: null,
  disputed_at: null,
  disputed_by: null,
  dispute_reason: null,
  returned_at: null,
  decided_at: null,
  cancelled_by: null,
  created_at: '2026-12-04T00:00:00Z',
  updated_at: '2026-12-04T00:00:00Z',
};

describe('toApiError', () => {
  it('maps database error codes and the points detail', () => {
    const e = toApiError({
      message: 'insufficient_points',
      details: '{"available": 4, "cost": 6}',
    });
    expect(e.code).toBe('insufficient_points');
    expect(e.translate('sv')).toBe('Du har 4 poäng. Den här kostar 6.');
    expect(e.translate('en')).toBe('You have 4 points. This costs 6.');
  });

  it('falls back to unknown', () => {
    const e = toApiError({ message: 'connection reset' });
    expect(e).toBeInstanceOf(ApiError);
    expect(e.code).toBe('unknown');
  });
});

describe('nextActions', () => {
  it('lets only the lender accept a request and only the borrower cancel it', () => {
    expect(nextActions(base, 'o')).toMatchObject({ accept: true, decline: true, cancel: false });
    expect(nextActions(base, 'b')).toMatchObject({ accept: false, cancel: true });
  });

  it('hides handover confirm once the user has confirmed', () => {
    const loan = {
      ...base,
      status: 'accepted' as const,
      borrower_handover_at: '2026-12-10T10:00:00Z',
    };
    expect(nextActions(loan, 'b').confirmHandover).toBe(false);
    expect(nextActions(loan, 'o').confirmHandover).toBe(true);
  });

  it('lets the borrower object within 48 h of the lender confirming the return', () => {
    const recent = {
      ...base,
      status: 'return_pending' as const,
      lender_return_at: new Date().toISOString(),
    };
    expect(nextActions(recent, 'b').dispute).toBe(true);
    expect(nextActions(recent, 'o').dispute).toBe(false);
    const old = {
      ...recent,
      lender_return_at: new Date(Date.now() - 49 * 3600 * 1000).toISOString(),
    };
    expect(nextActions(old, 'b').dispute).toBe(false);
  });
});
