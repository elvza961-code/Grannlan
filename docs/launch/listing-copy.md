# Store listing copy

> Draft copy for App Store and Google Play. Swedish is the primary locale; English (U.K.) is the second. Character limits are checked by `docs/launch/check-lengths.py`.

## Shared facts (keep consistent everywhere)

- Name: **GrannLån**
- Category: App Store **Lifestyle** (secondary: Social Networking). Google Play **Lifestyle**.
- Price: free, no in-app purchases, no ads.
- Distance: automatic by default (smallest radius with at least 20 items), manual up to 10 km. The copy avoids a fixed number except "up to 10 km"; update it and the FAQ if `docs/SPEC.md` changes.
- Launch is one neighbourhood at a time. Store availability is still all of Sweden, so the copy must not promise items everywhere; the app shows "needed in your area" where there are few listings.
- Support URL: `https://grannlan.se/hjalp` · Privacy URL: `https://grannlan.se/integritet` · Terms URL: `https://grannlan.se/villkor` · Account deletion URL: `https://grannlan.se/radera-konto` (placeholders until the domain exists)
- Marketing site and the legal pages must be live **before** submitting.

## Swedish (sv-SE)

**App name / Title (30):** GrannLån

**App Store subtitle (30):** Låna av grannar, betala poäng

**Play short description (80):** Låna saker av grannarna runt hörnet. Inga pengar, du betalar med poäng.

**App Store promotional text (170):** Borrmaskinen, stegen eller släpvagnen du behöver finns troligen redan hos en granne. Låna den med poäng du tjänar på att låna ut dina egna saker.

**App Store keywords (100, comma-separated, no spaces):**
`låna,låna ut,grannar,dela,verktyg,borrmaskin,stege,släpvagn,delningsekonomi,hållbart,kvarter,lokalt`

**Description (4000):**

> Behöver du en borrmaskin för ett hål? En stege en eftermiddag? En släpvagn till tippen? Med GrannLån lånar du av grannarna i stället för att köpa nytt.
>
> **Så funkar det**
> • Se vad grannarna närmast dig lånar ut, i en lista eller på kartan. Appen hittar själv rätt avstånd, och du kan välja upp till 10 km.
> • Skicka en förfrågan och bestäm upphämtning i chatten.
> • Betala med poäng i stället för pengar. Du får 10 poäng när du börjar, tjänar fler när du lånar ut och får påfyllning om saldot blir lågt.
> • Fasta priser per lån: skruvdragare 6 poäng, stege 8, släpvagn 20. Ingen prutning, inga överraskningar.
>
> **Tryggt mellan grannar**
> • Din adress visas aldrig. Andra ser bara ett ungefärligt avstånd.
> • Bekräfta överlämning och återlämning och ta bilder på skicket.
> • Betyg efter varje lån, anmälan och blockering.
> • Verifierade grannar med BankID (kommer snart).
> • Hjälp med tvister om något går sönder eller inte lämnas tillbaka.
>
> **Bra för plånboken och planeten**
> De flesta verktyg används bara några minuter under hela sin livstid. Genom att låna i stället för att köpa sparar du pengar, plats i förrådet och resurser.
>
> GrannLån är gratis, utan reklam och utan köp i appen. Du måste vara 18 år och bo i Sverige.

**What's new (first version):** Första versionen av GrannLån. Låna och låna ut saker till grannarna nära dig och betala med poäng.

## English (en-GB)

**App name / Title (30):** GrannLån

**App Store subtitle (30):** Borrow from your neighbours

**Play short description (80):** Borrow things from the neighbours around the corner. No cash, pay with points.

**App Store promotional text (170):** The drill, ladder or trailer you need is probably already in a neighbour's shed. Borrow it with points you earn by lending out your own things.

**App Store keywords (100):**
`borrow,lend,neighbours,neighbors,share,tools,drill,ladder,trailer,sharing economy,local,sustainable`

**Description (4000):**

> Need a drill for one hole? A ladder for an afternoon? A trailer for a trip to the tip? With GrannLån you borrow from your neighbours instead of buying new.
>
> **How it works**
> • See what the neighbours closest to you are lending, in a list or on the map. The app finds the right distance for you, and you can choose up to 10 km.
> • Send a request and arrange pickup in the chat.
> • Pay with points instead of money. You start with 10 points, earn more by lending, and get topped up if your balance runs low.
> • Fixed prices per loan: drill 6 points, ladder 8, trailer 20. No haggling, no surprises.
>
> **Safe between neighbours**
> • Your address is never shown. Others only see an approximate distance.
> • Confirm handover and return and take photos of the condition.
> • Ratings after every loan, plus reporting and blocking.
> • Neighbours verified with BankID (coming soon).
> • Help with disputes if something breaks or isn't returned.
>
> **Good for your wallet and the planet**
> Most tools are used for only minutes in their whole lifetime. Borrowing instead of buying saves money, storage space and resources.
>
> GrannLån is free, with no ads and no in-app purchases. You must be 18 or over and live in Sweden.

**What's new (first version):** The first version of GrannLån. Borrow and lend things with the neighbours near you and pay with points.

## Screenshots (to produce with the design thread)

Required: iPhone 6.9" (1320 × 2868) and iPad 13" (2064 × 2752) because `supportsTablet` is true; Play phone screenshots (min 2, 16:9 or 9:16, 320–3840 px), plus a 1024 × 500 Play feature graphic and a 512 × 512 Play icon.

Suggested sequence, each with a one-line caption in both languages:

1. Map and list of nearby items: "Se vad grannarna lånar ut" / "See what your neighbours lend"
2. Listing with fixed point price: "Fasta priser i poäng" / "Fixed prices in points"
3. Chat arranging pickup: "Bestäm upphämtning i chatten" / "Arrange pickup in the chat"
4. Handover with photos: "Bekräfta skicket med bilder" / "Confirm condition with photos"
5. Points balance and history: "Tjäna poäng när du lånar ut" / "Earn points by lending"
6. Privacy: approximate distance only: "Din adress visas aldrig" / "Your address is never shown"

Use realistic but fictional names and Swedish placeholder neighbourhoods. Do not show real addresses.
