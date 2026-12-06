# Legal texts (drafts)

> **These are drafts, not legal advice.** They were written from the product spec (`docs/SPEC.md`) and the QA acceptance criteria to give a lawyer something concrete to review. Have a Swedish lawyer review them before launch, especially the liability section of the terms and the retention periods in the privacy policy.

| File                                                                | What it is                              | Shown in the app                                                 |
| ------------------------------------------------------------------- | --------------------------------------- | ---------------------------------------------------------------- |
| [`terms.sv.md`](terms.sv.md) / [`terms.en.md`](terms.en.md)         | Terms of use (Användarvillkor)          | Sign-up (must accept), Settings, loan screen                     |
| [`privacy.sv.md`](privacy.sv.md) / [`privacy.en.md`](privacy.en.md) | GDPR privacy policy (Integritetspolicy) | Sign-up (must accept), Settings, store listings, public web page |
| [`faq.sv.md`](faq.sv.md) / [`faq.en.md`](faq.en.md)                 | FAQ (Vanliga frågor)                    | Settings and without signing in                                  |

The Swedish text is the binding version; the English text is a translation. Both say so.

## Placeholders to fill in before launch

| Placeholder                                                                       | Meaning                                                                    |
| --------------------------------------------------------------------------------- | -------------------------------------------------------------------------- |
| ~~`[BOLAGSNAMN]`~~                                                                | Filled in: **EZ Solutions**                                                |
| `[TODO: ORG.NR]`                                                                  | Organisationsnummer                                                        |
| `[TODO: ADRESS]`                                                                  | Postal address of the controller                                           |
| ~~`[KONTAKT-E-POST]`~~                                                            | Filled in: **elvza961@gmail.com**. Consider a domain address before launch |
| `[DATUM]`                                                                         | Date the version takes effect                                              |
| `[E-POSTLEVERANTÖR]`, `[SMS-LEVERANTÖR]`, `[KARTLEVERANTÖR]`, `[FELRAPPORTERING]` | Processors not yet chosen (see the privacy policy's processor table)       |

## Decisions these drafts assume (confirm or change)

1. **Minimum age 18** (confirmed by Elvis 2026-12-04). Loans create real obligations (care, return, liability), BankID is planned, and an 18+ rule keeps the app out of Google Play's Families policy and Apple's Kids rules. Changing this needs guardian consent wording and a different store setup.
2. **GrannLån is a platform, not a party to the loan.** The borrower is responsible for damage beyond normal wear and for loss; the lender is responsible for the item being safe and as described. GrannLån resolves disputes about points, not money.
3. **Points have no cash value**, cannot be bought, sold, transferred or cashed out. This keeps the points out of e-money and payment services rules. If points ever become purchasable, get legal advice first (Finansinspektionen, the limited-network exemption, consumer law, and Apple/Google in-app purchase rules).
4. **Supabase project in an EU region** (preferably `eu-north-1`, Stockholm). The privacy policy says data is stored in the EU.
5. **No tracking, no ads, no selling data.** This is what makes the App Store "Tracking: No" and the Play "Data shared: No" answers true. Any analytics SDK added later must be checked against `docs/launch/`.
6. **Location:** users type an address or tap "Locate me", which uses phone or browser GPS (with permission, only on tap) or an IP-based estimate. Search radius is automatic by default, manual up to 10 km.
7. **Research changes (approved by Elvis 2026-12-04):** monthly points top-up, listing bonus, 100-point cap, estimated item value on listings (no value limit, decided by Elvis) with lost items handled through disputes, one-time BankID verification, auto radius up to 10 km.
8. **Retention:** see the table in the privacy policy. Periods marked "(förslag)" are proposals.

## Versioning

AC-TERMS-1 and AC-TERMS-2 require storing which version a user accepted and asking again after a change. Each document carries a `Version` line (`YYYY-MM-DD`). Bump it on any material change, store it in the app config, and keep the old versions in git history.
