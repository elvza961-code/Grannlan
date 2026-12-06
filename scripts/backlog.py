# Generates docs/backlog/BACKLOG.md. Edit the data, re-run, commit.
import sys
OWN = {'H': 'Harness', 'FS': 'Fullstack', 'DS': 'Design', 'QA': 'QA', 'LA': 'Legal & launch'}
epics = []
def epic(key, name, goal):
    epics.append({'key': key, 'name': name, 'goal': goal, 'tickets': []})
def t(title, owner, ms, ac, refs='', deps='', status='To do', prio='P1', id=None):
    # Tickets added after the first numbering pass carry an explicit id so existing IDs never shift.
    epics[-1]['tickets'].append(dict(title=title, owner=owner, ms=ms, ac=ac, refs=refs, deps=deps, status=status, prio=prio, fixed_id=id))

epic('FND', 'Foundation and tooling', 'A repo where every role can build, test and ship safely.')
t('Monorepo scaffold: Expo app, shared package, pnpm workspaces', 'H', 'M0', [
  'Expo app runs on iOS, Android and web from apps/mobile', 'packages/shared holds domain constants, catalog, geo and loan rules', '`pnpm check` passes'], status='In review (PR #2)', prio='P0')
t('Lint, format, typecheck and unit test runners', 'H', 'M0', [
  'ESLint, Prettier, strict TypeScript across all workspaces', 'Vitest for shared, Jest + Testing Library for the app, coverage reports'], status='In review (PR #2)', prio='P0')
t('CI pipeline on every pull request', 'H', 'M0', [
  'Jobs: checks, Playwright web smoke, database (Supabase migrations + pgTAP)', 'Failing job blocks merge once branch protection is on'], status='In review (PR #2)', prio='P0')
t('Product spec in the repo', 'H', 'M0', ['docs/SPEC.md holds the requirements and every product decision'], status='In review (PR #2)', prio='P0')
t('QA test strategy, acceptance criteria and UAT plan', 'QA', 'M0', ['docs/qa/ covers every epic with AC IDs used by this backlog'], status='In review (PR #1)', prio='P0')
t('Branch protection: require CI checks on main', 'H', 'M0', ['checks, web-smoke and database are required; squash merge only'], deps='GL-3', prio='P0')
t('Supabase project and environments (local, staging, production)', 'FS', 'M0', [
  '`supabase start` works locally; staging and production projects exist', 'Secrets live in GitHub Actions secrets, never in the repo'], prio='P0')
t('Typed data layer: generated DB types and query hooks', 'FS', 'M0', [
  'database.ts is generated from the schema and checked in CI for drift', 'App uses createClient<Database>'], deps='GL-7', prio='P0')
t('Staging deploy: web preview per pull request and EAS builds', 'H', 'M1', [
  'Each PR gets a web preview link', 'EAS development and preview builds for iOS and Android', 'Migrations auto-apply to staging on merge'], deps='GL-3, GL-7')
t('Error tracking and basic analytics', 'H', 'M1', ['Crashes and API errors are reported with release version', 'No personal data in events'], prio='P2')
t('UAT seed data: personas at 0.8, 4.9, 5.0 and 5.2 km', 'FS', 'M1', ['Seed script creates the QA personas, listings and balances'], refs='docs/qa/uat-plan.md', deps='GL-7')

epic('DES', 'Design system and app shell', 'A sleek, modern, consistent UI that works in light and dark, Swedish and English.')
t('Design tokens: colors, type, spacing, radii, motion', 'DS', 'M0', ['design/tokens.ts is the single source; light and dark palettes'], status='In progress', prio='P0')
t('Points catalog with fixed prices per item type', 'DS', 'M0', ['design/points-catalog.json is the single source for app and DB seed'], refs='AC-LIST-1', status='In review (PR #2)', prio='P0')
t('Theme provider wired into the app (System, Light, Dark)', 'H', 'M1', ['apps/mobile/src/theme re-exports design/tokens.ts', 'Follows OS scheme live; user override persisted'], refs='AC-SET-4, AC-SET-5', deps='GL-12', prio='P0')
t('Core component library', 'DS', 'M1', ['Button, input, card, list row, chip, badge, avatar, empty state, toast', 'Each meets 44×44 tap targets and AA contrast in both themes'], refs='AC-UX-3, AC-UX-5', deps='GL-12')
t('Navigation shell: tabs and auth gate', 'FS', 'M1', ['Tabs: Utforska, Mina saker, Lån, Meddelanden, Profil', 'Signed-out users see only landing, sign-up and sign-in'], refs='AC-AUTH-1', deps='GL-16')
t('Screen designs for the core loop', 'DS', 'M1', ['Browse (list + map), item detail, request, loan detail, chat, profile, settings'], prio='P0')
t('i18n: Swedish default, English, no missing keys', 'H', 'M1', ['Typed string catalog; CI fails on missing keys', 'Device language picks the default on first launch'], refs='AC-UX-1, AC-SET-2, AC-SET-6')

epic('AUTH', 'Accounts and verification', 'Neighbors register, verify and keep a private, trusted profile.')
t('Sign up and sign in with email or phone (OTP)', 'FS', 'M1', ['Registration is required to use the app', 'Duplicate email is refused without revealing it exists', 'Sessions persist across restarts'], refs='AC-AUTH-1 to 3, 7 to 10, 13', deps='GL-7', prio='P0')
t('Email and phone verification gate', 'FS', 'M1', ['Unverified accounts cannot list, request or lend'], refs='AC-AUTH-4', deps='GL-19', prio='P0')
t('Profile with name, photo and hidden verified address', 'FS', 'M1', ['Address is geocoded server side and never returned to other users'], refs='AC-AUTH-11, AC-AUTH-12', deps='GL-19', prio='P0')
t('Row-level security for every table', 'FS', 'M1', ['Users can only read and change their own data; pgTAP tests prove it'], refs='AC-AUTH-11', deps='GL-7', prio='P0')
t('BankID one-time verification of new accounts (later)', 'FS', 'M3', ['BankID is used once at sign-up to verify identity; daily sign-in stays email/phone', 'One personal identity number per account', 'Broker: TIC Identity (about 145 SEK/month) to start, or Criipto/Idura (about €67/month); confirm with Elvis before signing up'], refs='AC-AUTH-6', prio='P3')

epic('PTS', 'Points economy and ledger', 'A fair, auditable points system where you earn by lending and spend by borrowing.')
t('Append-only ledger with available and held balances', 'FS', 'M1', ['Kinds: signup_grant, hold, release, payout, bonus, admin_adjust', 'No negative balance, enforced in the database', 'Ledger rows cannot be updated or deleted'], refs='AC-PTS-2, 11 to 14', deps='GL-7', prio='P0')
t('Signup grant of 10 points at verification', 'FS', 'M1', ['Exactly one +10 row per account, never before verification'], refs='AC-AUTH-5, AC-PTS-1', deps='GL-20, GL-24', prio='P0')
t('Points balance and transaction history screen', 'FS', 'M1', ['Shows available, held and every transaction with item and counterparty'], refs='AC-PTS-15', deps='GL-24')
t('Listing bonus: +3 points for each of the first 3 listings', 'FS', 'M1', ['Paid when the listing completes its first loan, not at creation', 'At most 3 listings per user and once per listing; values match packages/shared/src/economy.ts'], refs='AC-PTS-16', deps='GL-24, GL-30')
t('Monthly top-up: up to 3 points for anyone below 6', 'FS', 'M1', ['Monthly job tops balances (available + held) up toward 6, at most +3, never above 6', 'One bonus ledger row per user per month, idempotent on re-run'], deps='GL-24', prio='P0', id=72)
t('Balance cap of 100 points', 'FS', 'M1', ['Payouts and bonuses above 100 are not credited; the ledger records what was credited', 'Lenders near the cap see a warning nudging them to borrow'], deps='GL-24, GL-39', prio='P0', id=73)
t('Economy dashboard for admins', 'FS', 'M2', ['Points in circulation, bonuses per week, share of users at zero'], refs='AC-PTS-17', prio='P2')
t('Ledger reconciliation job', 'FS', 'M2', ['Nightly check that balances equal ledger sums and points are conserved'], refs='AC-PTS-11, AC-PTS-12', deps='GL-24')

epic('LIST', 'Listings', 'Neighbors show what they offer to lend.')
t('Create, edit, pause and remove a listing', 'FS', 'M1', ['Title, catalog type, photo, condition, description, availability', 'Price is always the catalog value', 'A listing on loan can be paused but not removed'], refs='AC-LIST-1 to 6, 8', deps='GL-21, GL-13', prio='P0')
t('Photo upload with compression and EXIF stripping', 'FS', 'M1', ['Images resized on upload; location metadata removed'], refs='AC-LIST-7', deps='GL-30')
t('My items screen', 'FS', 'M1', ['Owner sees all their listings with status and active loans'], deps='GL-30')

epic('SRCH', 'Browse, search and filter', 'Find what neighbors within 5 km have, for the dates you need.')
t('Proximity search capped at the distance limit (PostGIS)', 'FS', 'M1', ['Server never returns anything beyond MAX_DISTANCE_KM (10 km)', 'Distances are rounded; exact locations never leave the server'], refs='AC-SRCH-1, 2, 4, 9, 12', deps='GL-21, GL-30', prio='P0')
t('Filters: item text, category, dates and radius', 'FS', 'M1', ['Filters combine with AND; Swedish characters match', 'Radius options auto, 0.5, 1, 2, 5, 10 km (RADIUS_OPTIONS_KM)'], refs='AC-SRCH-3, 6, 7, 8, 10, 11', deps='GL-33', prio='P0')
t('Auto radius as the default', 'FS', 'M1', ['Default radius is the smallest option with at least 20 items (pickAutoRadius), up to 10 km', 'The chosen radius is shown and can be overridden'], deps='GL-33', prio='P0', id=74)
t('Map view with approximate locations', 'FS', 'M1', ['Pins offset 150 to 400 m; list alternative for accessibility'], refs='AC-SRCH-5, AC-A11Y-3', deps='GL-33')

epic('LOAN', 'Loan flow', 'Request, hand over, return and rate, with points moving safely.')
t('Loan state machine and RPCs in the database', 'FS', 'M1', ['Every transition in docs/qa/loan-state-machine.md with its ledger effect', 'Invalid transitions return 409; repeats are idempotent'], refs='AC-LOAN-1 to 3, AC-PTS-3 to 10', deps='GL-24', prio='P0')
t('Request an item for dates', 'FS', 'M1', ['Dates within availability; refused if points are short or overlapping'], refs='AC-DATE-1, 2, 6, AC-PTS-3', deps='GL-36', prio='P0')
t('Accept or decline; overlapping requests auto-declined', 'FS', 'M1', ['Concurrent accepts: exactly one wins'], refs='AC-DATE-3 to 5, AC-PTS-4, AC-PTS-7', deps='GL-36', prio='P0')
t('Handover and return confirmation with 48 h auto-payout', 'FS', 'M1', ['Both confirm handover; payout on both confirming or 48 h after the lender', 'Borrower objection opens a dispute'], refs='AC-LOAN-4 to 4d, AC-PTS-6', deps='GL-36', prio='P0')
t('Expiry and timeout jobs', 'FS', 'M1', ['Requests expire after 48 h; no handover by start + 48 h cancels and releases'], refs='AC-LOAN-5, AC-PTS-5', deps='GL-36')
t('Chat per loan', 'FS', 'M1', ['Opens with the request, visible only to the two participants'], refs='AC-LOAN-6, AC-SAFE-5', deps='GL-37')
t('Ratings after return', 'FS', 'M1', ['Each side rates once, 1 to 5 stars with optional comment; loan closes'], refs='AC-LOAN-7', deps='GL-39')
t('Loans screen: active, upcoming and history', 'FS', 'M1', ['Shows each loan state with the next action'], deps='GL-36')

epic('SAFE', 'Trust, safety and privacy', 'Neighbors feel safe lending and borrowing.')
t('Report and block users and listings', 'FS', 'M2', ['Reports reach an admin queue; blocking hides both ways', 'Required by App Store rules for apps with user content'], refs='AC-SAFE-1, AC-SAFE-2', deps='GL-30')
t('Disputes for damage or no-return', 'FS', 'M2', ['Points stay held until an admin resolves to returned or lost'], refs='AC-LOAN-8', deps='GL-39')
t('Banned items list and moderation admin view', 'FS', 'M2', ['Configurable banned categories and words', 'Admin actions logged; non-admins get 403; suspension'], refs='AC-MOD-1 to 4', deps='GL-44')
t('Estimated item value and lost-item process', 'FS', 'M1', ['Every listing has a required estimated value in SEK, shown to borrowers; no value ceiling (decided by Elvis)', 'Lost-item process: dispute resolved as lost pays the lender, flags the borrower and is explained in the terms'], refs='AC-LOAN-8', deps='GL-30, GL-45', prio='P0', id=75)
t('GDPR: data export and account deletion', 'FS', 'M2', ['Machine-readable export; deletion anonymises while keeping the ledger valid'], refs='AC-SAFE-3, AC-SAFE-4', deps='GL-24')
t('Terms of use and privacy policy with versioned acceptance', 'LA', 'M2', ['States responsibility for damage or loss and the dispute process', 'Re-acceptance on new versions'], refs='AC-TERMS-1 to 3')
t('FAQ in Swedish and English', 'DS', 'M2', ['Covers points, 48 h payout, disputes, privacy, BankID, impact figures'], refs='AC-TERMS-4, AC-IMP-4')

epic('NOTIF', 'Notifications', 'People hear about what matters, in their language.')
t('Push notifications (Expo) with email fallback', 'FS', 'M1', ['New request, accept/decline, chat, return confirmation with deadline', 'Tapping opens the right loan or chat'], refs='AC-NOTIF-1, 3, AC-LOAN-4d, AC-SET-3', deps='GL-36')
t('Reminder the day before the end date', 'FS', 'M1', ['Both parties, in local time'], refs='AC-NOTIF-2, AC-DATE-7', deps='GL-50')
t('Notification preferences', 'FS', 'M2', ['Each type can be turned off except security emails'], refs='AC-NOTIF-4', deps='GL-50', prio='P2')

epic('SET', 'Settings', 'Users control language, appearance and notifications.')
t('Settings screen: language and appearance', 'FS', 'M1', ['Svenska / English applies instantly', 'System / Ljust / Mörkt, persisted per user'], refs='AC-SET-1 to 5', deps='GL-14, GL-18', prio='P0')

epic('A11Y', 'Accessibility', 'Everyone can use GrannLån, including with a screen reader or large text.')
t('Screen reader labels and large text across main flows', 'DS', 'M1', ['VoiceOver and TalkBack complete every main flow; text up to 200%'], refs='AC-A11Y-1 to 5, AC-UX-3', deps='GL-15')
t('Automated accessibility checks in CI', 'H', 'M1', ['axe on web main screens; zero serious or critical violations'], refs='AC-A11Y-6', deps='GL-3')

epic('RES', 'Reservations and waitlist', 'Book ahead and get in line for popular items.')
t('Per-item availability calendar', 'FS', 'M2', ['Shows available, booked and unavailable days, not by colour alone; 90-day horizon'], refs='AC-RES-1, 2, 6, AC-A11Y-4', deps='GL-37')
t('Waitlist for booked periods', 'FS', 'M2', ['No points held; notified when a slot frees up; can leave'], refs='AC-RES-3 to 5', deps='GL-56, GL-50')

epic('WANT', '"Looking for" posts', 'Ask neighbors for something nobody has listed yet.')
t('Post, answer and close "Looking for" requests, shown as "needed in your area"', 'FS', 'M1', ['Open requests nearby are shown on the home screen as "needed in your area"', 'Visible within the search radius only; answer by linking a listing; expire after 14 days; banned items apply'], refs='AC-WANT-1 to 5', deps='GL-33')

epic('GRP', 'Neighbourhood groups', 'Share within a housing association (BRF) or street group.')
t('Create groups and invite members', 'FS', 'M2', ['Invite by link or code; admins can remove members'], refs='AC-GRP-1, AC-GRP-5', deps='GL-21')
t('Group-only listings', 'FS', 'M2', ['Never visible to non-members by any route', 'Open question for Elvis: do group listings follow the 5 km rule?'], refs='AC-GRP-2 to 4', deps='GL-59, GL-33')

epic('HAND', 'QR handover and photos', 'One-tap handover and evidence for disputes.')
t('QR code handover and return', 'FS', 'M2', ['Single-use, 10-minute codes tied to one loan and step; manual fallback', 'QR return pays out immediately, exactly once'], refs='AC-QR-1 to 5', deps='GL-39')
t('Before and after photos at handover and return', 'FS', 'M2', ['Up to 5 per step, server timestamped, visible to participants and dispute admins'], refs='AC-PHOTO-1 to 3', deps='GL-39, GL-31')

epic('GROW', 'Growth and engagement', 'Get neighbors in and keep them coming back.')
t('Invite a neighbor with bonus points', 'FS', 'M2', ['Personal invite code; bonus only when the invitee is verified; anti-farming'], refs='AC-INV-1 to 4', deps='GL-27')
t('Favorites and "notify me" alerts', 'FS', 'M2', ['Save items and neighbors; alert when a favorite frees up or a wanted type is listed nearby'], refs='AC-FAV-1 to 4', deps='GL-50')
t('Badges, starting with "Trusted neighbour"', 'FS', 'M3', ['Awarded after 10 good loans; revoked if rules stop holding'], refs='AC-BADGE-1, AC-BADGE-2', deps='GL-41', prio='P2')
t('Bundles such as "Festpaket"', 'FS', 'M3', ['Cost is the sum of catalog points; booking books every item atomically'], refs='AC-BUN-1 to 5', deps='GL-56', prio='P2')
t('Impact stats: money and CO₂ saved', 'FS', 'M3', ['Reference prices and CO₂ per catalog type with sources; per user and neighborhood'], refs='AC-IMP-1 to 4', deps='GL-13', prio='P2')

epic('REL', 'Quality and release', 'Ship to the App Store, Google Play and the web with confidence.')
t('Integration tests for ledger and concurrency (pgTAP)', 'QA', 'M1', ['No double spend, idempotency and overlap tests run against real Postgres in CI'], refs='AC-PTS-2 to 8, AC-DATE-3, 4', deps='GL-36', prio='P0')
t('End-to-end tests for the core loop', 'QA', 'M1', ['Sign up, list, search, request, accept, hand over, return, rate on web'], refs='AC-UX-2', deps='GL-42')
t('UAT round with personas', 'QA', 'M2', ['Run docs/qa/uat-plan.md on staging; log findings as tickets'], deps='GL-9, GL-11')
t('Store listings and privacy forms', 'LA', 'M3', ['App Store and Google Play listing copy, screenshots plan, privacy labels / data safety forms, age rating'], deps='GL-9', prio='P1')
t('App icons, splash and production release builds', 'H', 'M3', ['Final icon and splash from design/brand; Swedish and English app names from apps/mobile/brand.json (Grannlån in Swedish, Nearlend in English)', 'Production EAS builds and store submission profiles; production web hosting'], deps='GL-9, GL-12', prio='P1', id=78, status='In progress (icons and localized name in PR #2)')
t('Neighborhood-by-neighborhood launch plan', 'LA', 'M3', ['Pick the first neighborhood and a target of seeded real listings before opening', 'Invite flow, local outreach and success metrics (items per km², loans per week) per area', 'Criteria for opening the next neighborhood'], deps='GL-58, GL-70', prio='P0', id=76)
t('Seed the first neighborhood with real listings', 'LA', 'M3', ['Target number of real listings in place before invitations go out', 'Admin tooling or script to onboard seed lenders'], deps='GL-76, GL-30, GL-79', prio='P0', id=77)
t('Fill in deferred company details and first neighbourhood', 'LA', 'M3', ['EZ Solutions org. number and postal address replace [TODO: ORG.NR] and [TODO: ADRESS] in the terms and privacy policy', 'First launch neighbourhood chosen', 'Tracked in docs/launch/TODO.md; deferred by Elvis on 2026-12-06', 'Blocks the public store release'], deps='GL-48', prio='P0', id=79)

# number tickets
n = 0
for e in epics:
    for x in e['tickets']:
        if x['fixed_id']:
            x['id'] = f"GL-{x['fixed_id']}"
        else:
            n += 1; x['id'] = f'GL-{n}'
n = sum(len(e['tickets']) for e in epics)

# Release scope, agreed with Elvis on 2026-12-04: the first version covers accounts,
# listings, search within the distance cap, the loan flow with points, chat and settings,
# plus what those need to work and to launch. Everything else is post-launch.
MVP = {*range(1, 23), 24, 25, 26, 27, 30, 31, 32, 33, 34, 35, *range(36, 44), 44, 45, 46, 47, 48,
       50, 51, 53, 54, 55, 58, 68, 69, 70, 71, *range(72, 80)}
for e in epics:
    for x in e['tickets']:
        num = int(x['id'][3:])
        x['rel'] = 'MVP' if num in MVP else 'Post-launch'

out = []
w = out.append
w('# GrannLån backlog\n')
w('Internal tickets for every deliverable, grouped into epics. Reference ticket IDs in branch names, PR titles and commits, for example `GL-36: loan state machine`.\n')
w('This file is generated by `scripts/backlog.py`. Edit the data there and re-run it rather than editing the file by hand, so numbering stays stable. New tickets go at the end of their epic and take the next free number.\n')
w('**Owners:** Harness (tooling, CI), Fullstack (app + Supabase), Design (UI, tokens, content), QA (tests, UAT), Legal & launch (terms, privacy, store listings, launch plan).  ')
w('**Release:** `MVP` is the first version (accounts, listings, search within the distance cap, loan flow with points and the economy rules, chat, settings, "needed in your area", and what they need to launch). `Post-launch` waits until the MVP ships. Work MVP tickets first.  ')
w('**Milestones (order of work):** M0 Foundation, M1 core loop, M2 trust and engagement, M3 growth and launch.  ')
w('**Priority:** P0 blocks the milestone, P1 needed for it, P2 nice to have, P3 later.  ')
w('**Status:** To do, In progress, In review (PR), Done.  ')
w('**Acceptance criteria:** the bullets are the summary; the AC IDs point to the full, testable criteria in `docs/qa/acceptance-criteria.md`.\n')
w('## Overview\n')
w('| Epic | Tickets | MVP | Post-launch |'); w('| --- | --- | --- | --- |')
for e in epics:
    ids = [x['id'] for x in e['tickets']]
    cnt = {m: sum(1 for x in e['tickets'] if x['rel']==m) for m in ['MVP','Post-launch']}
    w(f"| {e['key']}: {e['name']} | {', '.join(ids)} | " + ' | '.join(str(cnt[m] or '') for m in ['MVP','Post-launch']) + ' |')
mv = sum(1 for e in epics for x in e['tickets'] if x['rel']=='MVP')
w(f'\nTotal: {n} tickets, {mv} in the MVP.\n')
w('## MVP checklist\n')
for e in epics:
    xs = [x for x in e['tickets'] if x['rel']=='MVP']
    if xs: w(f"- **{e['key']}:** " + ', '.join(f"{x['id']} {x['title']}" for x in xs))
w('')
for e in epics:
    w(f"## {e['key']}: {e['name']}\n")
    w(f"{e['goal']}\n")
    w('| ID | Ticket | Owner | Release | Milestone | Priority | Depends on | Status |'); w('| --- | --- | --- | --- | --- | --- | --- | --- |')
    for x in e['tickets']:
        w(f"| {x['id']} | {x['title']} | {OWN[x['owner']]} | {x['rel']} | {x['ms']} | {x['prio']} | {x['deps'] or ''} | {x['status']} |")
    w('')
    for x in e['tickets']:
        w(f"### {x['id']}: {x['title']}\n")
        w(f"{OWN[x['owner']]} · {x['rel']} · {x['ms']} · {x['prio']}\n")
        for a in x['ac']: w(f'- [ ] {a}')
        if x['refs']: w(f"\nAcceptance criteria: {x['refs']}")
        w('')
open(sys.argv[1], 'w').write('\n'.join(out))
print(n)
