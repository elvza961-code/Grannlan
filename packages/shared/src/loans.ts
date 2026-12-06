/**
 * Loan lifecycle. Source of truth for the flow: docs/qa/loan-state-machine.md.
 *
 * Points are held from the borrower when the lender accepts. The lender is paid when
 * both confirm the return, or automatically 48 h after the lender confirms the return
 * if the borrower has not objected (objection moves the loan to `disputed`).
 */
export const LOAN_STATUSES = [
  'requested',
  'accepted',
  'declined',
  'cancelled',
  'expired',
  'on_loan',
  'return_pending',
  'returned',
  'disputed',
  'lost',
  'closed',
] as const;
export type LoanStatus = (typeof LOAN_STATUSES)[number];

/** Ledger transaction kinds (append-only). Mirrors the DB enum. */
export const LEDGER_KINDS = [
  'signup_grant',
  'hold',
  'release',
  'payout',
  'bonus',
  'admin_adjust',
] as const;
export type LedgerKind = (typeof LEDGER_KINDS)[number];

/** Hours a request can stay unanswered, and the auto-payout window after the lender confirms return. */
export const REQUEST_EXPIRY_HOURS = 48;
export const RETURN_AUTO_PAYOUT_HOURS = 48;

const TRANSITIONS: Record<LoanStatus, readonly LoanStatus[]> = {
  requested: ['accepted', 'declined', 'cancelled', 'expired'],
  accepted: ['on_loan', 'cancelled'],
  on_loan: ['return_pending', 'returned', 'disputed'],
  return_pending: ['returned', 'disputed'],
  disputed: ['returned', 'lost'],
  returned: ['closed'],
  declined: [],
  cancelled: [],
  expired: [],
  lost: [],
  closed: [],
};

export function canTransition(from: LoanStatus, to: LoanStatus): boolean {
  return TRANSITIONS[from].includes(to);
}

/** A loan is open while it can still move to another state. */
export function isOpenLoan(status: LoanStatus): boolean {
  return TRANSITIONS[status].length > 0;
}

/** States in which the borrower's points are held (reserved but not yet paid out). */
export function pointsAreHeld(status: LoanStatus): boolean {
  return ['accepted', 'on_loan', 'return_pending', 'disputed'].includes(status);
}
