import { RETURN_AUTO_PAYOUT_HOURS } from '@grannlan/shared';
import type { Enums, Tables } from '@/types/database';
import { supabase } from '@/lib/supabase';
import { unwrap } from './errors';
import { requireUserId } from './profile';

export type Loan = Tables<'loans'>;
export type LoanStatus = Enums<'loan_status'>;
export type LoanRole = 'borrower' | 'lender';

/** Every call below is idempotent: repeating it (double tap, retry) changes nothing. */

export async function requestLoan(
  listingId: string,
  start: string,
  end: string,
  message?: string,
): Promise<Loan> {
  return unwrap(
    await supabase.rpc('request_loan', {
      p_listing: listingId,
      p_start: start,
      p_end: end,
      p_message: message,
    }),
  );
}

export async function acceptLoan(loanId: string): Promise<Loan> {
  return unwrap(await supabase.rpc('respond_to_loan', { p_loan: loanId, p_accept: true }));
}

export async function declineLoan(loanId: string): Promise<Loan> {
  return unwrap(await supabase.rpc('respond_to_loan', { p_loan: loanId, p_accept: false }));
}

export async function cancelLoan(loanId: string): Promise<Loan> {
  return unwrap(await supabase.rpc('cancel_loan', { p_loan: loanId }));
}

export async function confirmHandover(loanId: string): Promise<Loan> {
  return unwrap(await supabase.rpc('confirm_handover', { p_loan: loanId }));
}

export async function confirmReturn(loanId: string): Promise<Loan> {
  return unwrap(await supabase.rpc('confirm_return', { p_loan: loanId }));
}

/** Either party while on loan, or the borrower within 48 h of the lender confirming the return. */
export async function disputeLoan(loanId: string, reason: string): Promise<Loan> {
  return unwrap(await supabase.rpc('dispute_loan', { p_loan: loanId, p_reason: reason }));
}

export async function getLoan(loanId: string): Promise<Loan> {
  return unwrap(await supabase.from('loans').select('*').eq('id', loanId).single());
}

/** Loans where the user is borrower, lender or either, newest first. */
export async function getMyLoans(role?: LoanRole, statuses?: LoanStatus[]): Promise<Loan[]> {
  const me = await requireUserId();
  let q = supabase.from('loans').select('*').order('created_at', { ascending: false });
  if (role === 'borrower') q = q.eq('borrower_id', me);
  else if (role === 'lender') q = q.eq('lender_id', me);
  else q = q.or(`borrower_id.eq.${me},lender_id.eq.${me}`);
  if (statuses?.length) q = q.in('status', statuses);
  return unwrap(await q);
}

/** What the signed-in user can do next on a loan, for the action buttons. */
export function nextActions(loan: Loan, me: string) {
  const isLender = loan.lender_id === me;
  const isBorrower = loan.borrower_id === me;
  const s = loan.status;
  return {
    accept: isLender && s === 'requested',
    decline: isLender && s === 'requested',
    cancel: (isBorrower && s === 'requested') || ((isLender || isBorrower) && s === 'accepted'),
    confirmHandover:
      s === 'accepted' &&
      ((isLender && !loan.lender_handover_at) || (isBorrower && !loan.borrower_handover_at)),
    confirmReturn:
      (s === 'on_loan' || s === 'return_pending') &&
      ((isLender && !loan.lender_return_at) || (isBorrower && !loan.borrower_return_at)),
    dispute:
      (s === 'on_loan' && (isLender || isBorrower)) ||
      (s === 'return_pending' &&
        isBorrower &&
        loan.lender_return_at !== null &&
        Date.now() <
          new Date(loan.lender_return_at).getTime() + RETURN_AUTO_PAYOUT_HOURS * 3600 * 1000),
  };
}
