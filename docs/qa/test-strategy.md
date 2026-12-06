# Test strategy

The stack is still being chosen by the harness and fullstack roles. Tool names below are the defaults QA will use unless the stack says otherwise.

## Layers

| Layer       | Covers                                                                       | Default tool                                         | Runs                             |
| ----------- | ---------------------------------------------------------------------------- | ---------------------------------------------------- | -------------------------------- |
| Unit        | Pure logic: distance calc, date overlap, state transition table, catalog     | Jest or Vitest                                       | Every PR                         |
| Integration | API + real Postgres: ledger, state machine, auth, authorization, concurrency | Jest/Vitest + Supertest against a Postgres container | Every PR                         |
| E2E web     | Main user journeys in a browser                                              | Playwright                                           | Every PR (smoke), nightly (full) |
| E2E mobile  | Main journeys on iOS and Android                                             | Maestro                                              | Nightly and before release       |
| Manual UAT  | [uat-plan.md](uat-plan.md)                                                   | People on real devices                               | Before each release              |

## Must-have tests for the riskiest areas

1. **Ledger property test.** Generate random sequences of request/accept/decline/cancel/handover/return/dispute across several users and run them, including concurrently. After each sequence assert: no negative available or held (AC-PTS-2), balances equal ledger sums (AC-PTS-11), and points are conserved (AC-PTS-12).
2. **Concurrency tests.** Fire parallel accepts for the double-spend case (AC-PTS-7) and the overlapping-dates case (AC-DATE-4) against a real database, 50 iterations each. Both must pass every time.
3. **Transition matrix.** For every (state, event, actor) combination, assert allowed ones match [loan-state-machine.md](loan-state-machine.md) and all others return 409 with no change (AC-LOAN-2, 3).
4. **Proximity boundary.** Fixtures at 9.99, 10.00, 10.01 km (relative to `MAX_DISTANCE_KM`) and far away, 4.99/5.00/5.01 km with radius 5, and a client radius of 50 (AC-SRCH-1, 2).
5. **Authorization sweep.** For each endpoint, call it as an unauthenticated user and as another user (AC-AUTH-1, 11, 12).

## CI gates

- A PR cannot merge if unit, integration or web smoke tests fail.
- Coverage on the ledger and loan modules is at least 90% lines and branches.
- The conservation and reconciliation checks run after the integration suite.

## How PRs are reviewed by QA

QA reviews each feature PR against the IDs it claims. A review lists:

- which AC IDs are covered by tests in the PR, and which are missing,
- bugs found, each in the format below.

## Bug report format

```
Title: [AREA] Short description (AC-ID)
Severity: Blocker | Critical | Major | Minor
Build / platform: e.g. web staging abc123, iPhone 13 iOS 17
Steps:
1. ...
Expected: ...
Actual: ...
Evidence: screenshot, log, request/response
```
