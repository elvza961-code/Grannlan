# GrannLån design

Visual preview of every screen: the GrannLån design canvas (link in the PR description).
Source of truth for code: `design/tokens.ts` (tokens, light and dark) and `design/points-catalog.json` (item types and points).

## Look

Warm, calm and clear. Sand background, forest green for actions, amber only for points.
Headings in Space Grotesk, everything else in Inter. Swedish first, English second; all strings go through `apps/mobile/src/i18n`.

| Role                                 | Light                                              | Dark                                          |
| ------------------------------------ | -------------------------------------------------- | --------------------------------------------- |
| Background                           | `#F6F5F0`                                          | `#0F1512`                                     |
| Surface (cards, sheets)              | `#FFFFFF`                                          | `#18201C`                                     |
| Text                                 | `#17211C`                                          | `#ECEFEA`                                     |
| Muted text                           | `#5B6660`                                          | `#A3ADA7`                                     |
| Primary (buttons, links, active tab) | `#1E6B47`, white text                              | `#4FB283`, dark text                          |
| Points                               | `#F4B740` coin, `#FDF1D6` pill with `#5A3D00` text | same coin, `#3A2F14` pill with `#F7CF7A` text |

Every text/background pair in `tokens.ts` was checked for WCAG AA (4.5:1); the lowest is muted text on sunken surface at 4.83:1.

## Using the tokens

```ts
import { getTheme, resolveScheme } from '../../design/tokens';
const scheme = resolveScheme(userPref /* 'system' | 'light' | 'dark' */, useColorScheme());
const t = getTheme(scheme);
// t.colors.primary, t.typography.title, t.space[4], t.radius.lg, t.colors.status.active
```

- Spacing is a 4 pt scale (`space[1]` = 4 … `space[16]` = 64). Screen side padding is 20.
- Radii: 8 small chips and tags, 12 inputs and small buttons, 16 cards, 24 sheets and the map card, pill for chips and points.
- Loan status colors and sv/en labels: `colors.status.<requested|accepted|active|returnPending|disputed|completed|lost|declined|cancelled|expired|overdue|available>`, matching the backend statuses.
- Distance copy must read `MAX_DISTANCE_KM` from config; `layout.maxDistanceKm` is only the design default. Distance options: Auto / 0,5 / 1 / 2 / 5 / 10 km, default Auto. Auto shows the radius the search actually used from `radius_km`, e.g. "Auto (2 km)".
- Fonts: `npx expo install @expo-google-fonts/inter @expo-google-fonts/space-grotesk expo-font` in `apps/mobile`.

## Components

| Component         | Spec                                                                                                                                                                                                  |
| ----------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Button, primary   | Height 52 (56 for the main action at the bottom of a screen), radius 14, `primary` fill, Inter 600 16. Pressed: `primaryPressed`. Disabled: 40% opacity. Loading: spinner replaces label, width kept. |
| Button, secondary | Same size, 1.5 px `text` border, transparent fill. Destructive variant: `danger` border and text.                                                                                                     |
| Button, tonal     | Height 44, `primarySoft` fill, `onPrimarySoft` text.                                                                                                                                                  |
| Icon button       | 44×44, round, surface fill with `border`; always has an accessibility label.                                                                                                                          |
| Text input        | Height 48, radius 12, `borderStrong` border, label above in 13/600. Error: `danger` border and message below.                                                                                         |
| Search field      | Input with a search icon, radius 14. Filter button beside it: 48×48, `text` fill.                                                                                                                     |
| Chip              | Pill, 8/12 padding, 13–14 px. Selected: `text` fill with white text. Unselected: surface with `borderStrong`.                                                                                         |
| Segmented control | `surfaceSunken` track, radius 12, 4 px inset; selected segment is surface with 600 weight. Used for Lista/Karta, distance, condition, theme.                                                          |
| Points pill       | Amber coin with "P" plus the number; `pointsSoft` background, `onPointsSoft` text, tabular numbers. Always shown next to a price or balance.                                                          |
| Status tag        | Radius 8, 11–12 px bold uppercase label from `colors.status`.                                                                                                                                         |
| Listing card      | Photo on top (4:3 in the 2-column grid), title, points pill, then "distance · name · ★ rating" in caption. Whole card is one link.                                                                    |
| Bottom sheet      | Radius 24 top corners, grab handle 40×5, `overlay` behind. Used for Filter.                                                                                                                           |
| Tab bar           | Height 84 incl. safe area. Utforska, Mina lån, centre "+" (48×48 primary, radius 16), Chatt, Profil. Active tab is `primary` with 600 weight.                                                         |
| Timeline          | Vertical steps: done = primary dot with check, current = amber dot and bold label, upcoming = outlined dot and muted label.                                                                           |
| Toggle            | 50×30 track, `primary` when on.                                                                                                                                                                       |

## Screens

MVP screens are 1–10 and 16–19 below (GL-17 core loop, GL-48 terms). 11–15 are post-launch.

1. **Registration**: email or mobile number with a one-time code. Shows the 10 starting points and that the address is never shown. BankID comes later as a profile badge.
2. **Browse, list**: area name, points balance pill, search, filter button, active filter chips, Lista/Karta toggle, 2-column cards. Empty state: "Inga saker inom {radius} km. Prova {next} km." where next is the next option up from the current radius (no suggestion at the largest), with a button that widens the radius.
3. **Browse, map**: approximate circles per item, never on the house; your position in blue; radius ring; a card for the selected pin; "Platser visas ungefärligt" note.
4. **Filter** (sheet): item text, category chips, from/to dates, distance segments (Auto plus fixed radii; label shows "Auto (N km)"), "Bara saker jag har poäng till", "Visa N saker".
5. **Listing**: photos, status, title, category, condition and estimated value ("värde ca 2 500 kr", borrowers only), points pill, description, owner card with rating and group, chosen dates, sticky footer with cost and "Saldo efter". Insufficient points: inline alert "Du har 4 poäng. Den här kostar 6." and the button is disabled.
6. **Create listing**: photos, title, category chips, then the item types from the points catalog as a radio list with points; a required "Uppskattat värde (kr)" field (numeric, no upper limit, note that only borrowers see it); condition; next step is availability. Points are per loan.
7. **Request (owner)**: requester card with rating and badges, pickup and return, "+6 poäng vid retur", message, Godkänn / Neka (no counter-offer in the MVP). Near the 100 cap, a nudge shows the real payout: "Du får bara +2, du närmar dig taket 100." Explains that points are reserved on accept.
8. **Loan status**: timeline requested → accepted (points reserved) → handover (QR scan + before photo) → return confirmed by lender (after photo) → completed and rating (lender paid).
   8b. **Return, dispute and closed loans** (Mina lån):
   - _return_pending_, borrower: "Utlånaren har bekräftat återlämning. Poängen betalas ut [dag, tid] om du inte invänder." with Stämmer / Invänd. Invänd opens a sheet with a required reason and optional photos. Lender: "Väntar på bekräftelse, betalas senast [tid]."
   - _disputed_, both parties: "[Namn] har invänt: "[anledning]". N poäng är fortsatt reserverade tills supporten har avgjort." plus a link to add photos and a comment. After resolution: "Avgjort: återlämnad, poängen betalda" or "Avgjort: förlorad".
   - _expired / auto-cancelled_ in Avslutade with the reason: "Ingen svarade inom 48 h", "Ingen överlämning, poängen återförda".
   - _open_dispute_ error on Skicka förfrågan: "Du har en pågående tvist. Du kan låna igen när den är avgjord." (button disabled). QR code card, photo slots, chat shortcut.
9. **Chat**: loan banner with status and link, bubbles (own = primary), shared pickup location card visible only to the two people, photo attach.
10. **Profile**: available and reserved points, invite CTA, money and CO₂ saved, badges, "Verifiera med BankID · snart", points history with signed amounts. Bonus rows use the backend note ("Månadspåfyllning", "Bonus för annons N"). When the 100-point cap swallows a payout or bonus, the row shows "+0 (taket 100 nått)" in muted text. From 80 points, an amber note under the balance reads "Du närmar dig taket 100. Låna något för att inte gå miste om poäng."
11. **Calendar** (post-launch): month grid, booked dates greyed and struck through, selected range banded, waitlist ("Ställ dig i kö").
12. **Looking for** (post-launch): posts by neighbours with "Jag har en" and "Svara".
13. **Bundles** (post-launch): bundle of items with sum and discounted bundle price.
14. **Favourites and alerts** (post-launch): saved searches with toggles, favourite items and neighbours.
15. **Invite** (post-launch): invite code, +5 points when the invitee joins and lists something, neighbourhood impact.
16. **Group / BRF**: group header, tabs, association-owned items at 0 points for members.
17. **Settings** (shown in dark mode): Appearance System/Ljust/Mörkt, Svenska/English, notification toggles, help, terms, data export, delete account.
18. **Help, FAQ and terms**: searchable FAQ accordion, banned items list, terms on damage responsibility, contact.
19. **Admin, reports** (web): side menu, summary tiles, reports table with type, target, reason, reporter, age, Granska / Ta bort. Stacks at phone width; the table scrolls sideways.

## States every action needs

Loading (skeleton cards for lists, spinner in buttons), success (toast or inline confirmation), error (inline message with retry), offline (top banner "Du är offline", actions disabled), empty (illustration-free text plus one action).

## Accessibility (GL-54)

- Touch targets at least 44×44 pt; contrast at least 4.5:1 for text (checked for both themes).
- Every icon-only button has an accessibility label in Swedish and English.
- Support Dynamic Type / font scaling up to 200%: no fixed heights on text containers; cards grow.
- Status is never shown by colour alone: tags carry a text label, the calendar strikes through booked dates.
- Screen reader order follows the visual order; the points pill reads as "6 poäng".
- Respect reduced motion: skip the sheet and timeline animations.
- Layouts work from 360 px wide.
