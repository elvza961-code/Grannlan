# Neighbourhood-by-neighbourhood launch plan (GL-76, GL-77)

> Draft plan based on the research report ("GrannLån: market, distance, BankID and points economy"). Lending apps fail from too few items nearby, not from missing features, so GrannLån opens one neighbourhood at a time and fills it before it opens.

## 1. Pick the first neighbourhood

Choose an area where Elvis (or a founding member) has a real network, and where density is high enough that the auto radius stays small:

| Criterion         | Target                                                                                                                   |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------ |
| Density           | Town or suburb (≥ 1,500 people per km²), so 2 km reaches about 19,000 people                                             |
| Housing           | Villas, terraced houses or a large tenant/owner association (bostadsrättsförening): people with tools, sheds and garages |
| Existing channels | A Facebook group, a housing association newsletter, a notice board, a local school or sports club                        |
| Founding members  | At least 10 people who agree to list items before launch                                                                 |

## 2. Opening threshold

A neighbourhood **opens** (people can request loans) when, within the 2 km auto radius:

- at least **50 verified members** (Nextdoor's minimum; aim for 100), and
- at least **60 available listings** across at least **6 catalog categories**, so a new user's auto radius finds 20 items.

Before it opens, people who sign up can still create a profile, list items and post "Looking for" requests (GL-58), and see a progress bar such as "32 av 50 grannar har gått med". Their listings count toward the threshold.

## 3. Seed the first neighbourhood (GL-77)

Seed with **real items from real people**, never fake listings: the terms require lenders to own what they list, and fake supply would break trust on the first request.

1. **Founding lenders (week −3):** recruit 10–15 people in person. Each lists 4–8 items in one sitting with help from the team (photos, catalog type, estimated value). Target 60+ listings.
2. **High-demand items first:** drill, ladder, step ladder, pressure washer, trailer, lawnmower, folding chairs and table, tent, projector. These appear first in "needed in your area".
3. **Wanted board (week −2):** ask the neighbourhood channels "what would you borrow?" and post the answers as "Looking for" requests. Each request shows lenders what to list.
4. **Invite wave (week −1):** a flyer in letterboxes and a post in local groups, with a QR code to the app and the progress bar. Founding members each invite 3 neighbours.
5. **Open (week 0):** when the threshold is met. Announce in the same channels with photos of real items.
6. **First loans:** each founding member borrows one item in the first week, so new users see activity and ratings.

The 12+ Google Play closed-test testers and TestFlight testers should be founding members of this neighbourhood: the 14-day test then doubles as the seeding period.

## 4. Measure before opening the next one

Track weekly per neighbourhood. Move to the next neighbourhood when the first one has held these for four weeks:

| Metric                                                         | Healthy                                                         |
| -------------------------------------------------------------- | --------------------------------------------------------------- |
| Share of searches where auto radius finds 20 items within 2 km | ≥ 80%                                                           |
| Requests blocked by balance                                    | ≤ 30% (the research simulation predicts about 29% with top-ups) |
| Requests accepted within 48 h                                  | ≥ 70%                                                           |
| Loans per active member per month                              | ≥ 0.5                                                           |
| "Looking for" posts answered within a week                     | ≥ 50%                                                           |
| Disputes per 100 loans                                         | ≤ 3                                                             |

## 5. Next neighbourhoods

Expand to an **adjacent** area, so its 2 km radius overlaps the first and starts with some supply. Repeat steps 3–5 with founding members recruited by existing users ("Bjud in en granne").

## Open questions

1. **TODO (deferred by Elvis 2026-12-06):** which neighbourhood is first? Tracked in `docs/launch/TODO.md`.
2. Does the app gate requests until the threshold is met (needs a small feature in GL-58 / search), or is the threshold only an internal go/no-go for marketing?
