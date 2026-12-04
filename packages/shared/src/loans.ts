/**
 * Loan lifecycle. Points are reserved from the borrower when the owner accepts,
 * and paid to the lender when both confirm the return.
 */
export const LOAN_STATUSES = [
  'requested',
  'accepted',
  'declined',
  'cancelled',
  'handed_over',
  'returned',
  'disputed',
] as const;
export type LoanStatus = (typeof LOAN_STATUSES)[number];

const TRANSITIONS: Record<LoanStatus, readonly LoanStatus[]> = {
  requested: ['accepted', 'declined', 'cancelled'],
  accepted: ['handed_over', 'cancelled'],
  handed_over: ['returned', 'disputed'],
  disputed: ['returned'],
  declined: [],
  cancelled: [],
  returned: [],
};

export function canTransition(from: LoanStatus, to: LoanStatus): boolean {
  return TRANSITIONS[from].includes(to);
}

export function isOpenLoan(status: LoanStatus): boolean {
  return TRANSITIONS[status].length > 0;
}
