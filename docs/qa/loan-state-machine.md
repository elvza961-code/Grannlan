# Loan state machine and ledger effects

All point movements happen **server side, inside one database transaction** together with the state change. The client never computes balances.

## Balances

Each user has two derived numbers, both computed from the transaction ledger (never stored as a free-standing editable field, or if cached, always reconciled against the ledger):

- **available** = points the user can spend
- **held** = points reserved for accepted loans where the user is the borrower

**Payout rule (decided by Elvis, 2026-12-04):** the lender is paid when both confirm the return, or automatically 48 hours after the lender confirms if the borrower hasn't objected. An objection moves the loan to DISPUTED.

**Balance cap:** available + held ≤ 100. Payouts and bonuses credit only up to the cap; the uncredited remainder is recorded on the ledger row so conservation can still be checked.

`available >= 0` and `held >= 0` must hold at all times. `available + held` changes only through the transactions listed below.

## Ledger transaction types

| Type           | Effect                                        | When                                                                                                                                |
| -------------- | --------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| `SIGNUP_GRANT` | borrower.available +10                        | Once per account, on verified registration                                                                                          |
| `HOLD`         | borrower.available −cost, borrower.held +cost | Loan accepted                                                                                                                       |
| `RELEASE`      | borrower.held −cost, borrower.available +cost | Accepted loan cancelled before handover, or dispute resolved in borrower's favour                                                   |
| `PAYOUT`       | borrower.held −cost, lender.available +cost   | Loan returned (both confirmed, or lender confirmed and 48 h passed with no objection), or dispute resolved in lender's favour       |
| `BONUS`        | user.available +n                             | Monthly top-up toward 6 (max +3), +3 for each of the first 3 listings, later 5-star/invite. Each rule pays at most once per trigger |
| `ADMIN_ADJUST` | ±n with mandatory reason                      | Support only, audited                                                                                                               |

Every transaction row stores: id, user id, loan id (if any), type, amount, resulting available and held, timestamp, actor. Rows are append-only.

## States

```
REQUESTED ──accept──▶ ACCEPTED ──both confirm handover──▶ ON_LOAN ──lender confirms return──▶ RETURN_PENDING ──borrower confirms or 48h──▶ RETURNED ──▶ (ratings) ──▶ CLOSED
    │                    │                                   │
    ├─decline─▶ DECLINED ├─cancel─▶ CANCELLED                └─dispute─▶ DISPUTED ──admin──▶ RETURNED | LOST
    ├─cancel──▶ CANCELLED│
    └─48h─────▶ EXPIRED  └─(start date + 48h without handover)─▶ CANCELLED
```

## Transition table

| From                        | Event                           | Actor              | To                                 | Ledger                                                 |
| --------------------------- | ------------------------------- | ------------------ | ---------------------------------- | ------------------------------------------------------ |
| —                           | create request                  | borrower           | REQUESTED                          | none (balance checked: available ≥ cost)               |
| REQUESTED                   | accept                          | lender             | ACCEPTED                           | `HOLD` (fails and stays REQUESTED if available < cost) |
| REQUESTED                   | decline                         | lender             | DECLINED                           | none                                                   |
| REQUESTED                   | cancel                          | borrower           | CANCELLED                          | none                                                   |
| REQUESTED                   | timeout 48h                     | system             | EXPIRED                            | none                                                   |
| ACCEPTED                    | cancel                          | borrower or lender | CANCELLED                          | `RELEASE`                                              |
| ACCEPTED                    | no handover by start + 48h      | system             | CANCELLED                          | `RELEASE`                                              |
| ACCEPTED                    | confirm handover (first party)  | either             | ACCEPTED (flag set)                | none                                                   |
| ACCEPTED                    | confirm handover (second party) | the other          | ON_LOAN                            | none                                                   |
| ON_LOAN                     | confirm return                  | borrower           | ON_LOAN (flag set)                 | none                                                   |
| ON_LOAN                     | confirm return                  | lender             | RETURN_PENDING (48 h timer starts) | none                                                   |
| ON_LOAN (borrower flag set) | confirm return                  | lender             | RETURNED                           | `PAYOUT` to lender                                     |
| RETURN_PENDING              | confirm return                  | borrower           | RETURNED                           | `PAYOUT` to lender                                     |
| RETURN_PENDING              | 48 h pass with no objection     | system             | RETURNED                           | `PAYOUT` to lender                                     |
| RETURN_PENDING              | object                          | borrower           | DISPUTED                           | none (points stay held)                                |
| ON_LOAN                     | open dispute                    | either             | DISPUTED                           | none (points stay held)                                |
| DISPUTED                    | resolve returned                | admin              | RETURNED                           | `PAYOUT`                                               |
| DISPUTED                    | resolve lost/damaged            | admin              | LOST                               | `PAYOUT` (default; see Q5)                             |
| RETURNED                    | both rated or 14 days pass      | system             | CLOSED                             | none                                                   |

Any event not in this table must be rejected with a 409 (or equivalent) and must not change state or ledger. Repeating an event (double tap, retry) must be idempotent.
