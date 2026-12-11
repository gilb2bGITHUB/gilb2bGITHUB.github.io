# Master Admin Console Note — NRL-2026-0520-001

**Subject:** Blue Flame Special storefront preservation guard
**Status:** ACTIVE · ADDITIVE-ONLY · MASTER ADMIN PROTECTED

## Protected live signals
- Header control: `Open Blue Flame Special in-house store`
- Promo media: `/media/blue-flame-special-promo.mp4`
- Storefront title: `Blue Flame Special — In-House Storefront`
- Merchandise panes: instruments/product cards with scrollable catalog
- Required benchmark product: `Neon Green Triangle Electric Guitar`

## Diagnostic finding
The storefront code, header entrypoint, promo video, merchandise panes, and green triangle guitar asset are present and verified in preview. If the storefront appears “gone,” first check whether the User Access Disclosure / disclaimer gate is currently covering the main app, or whether the storefront dialog is still in the promo phase before the merchandise panes unlock.

## Permanent prevention rule
Any future change touching the header, SearchInterface, BlueFlameSpecialStore, storefront media/assets, product catalog migrations, or access-disclaimer flow must preserve the protected live signals above. Removal, rename, hiding, or functional diminishment requires explicit Master Admin consent and must be logged.

## Regression coverage
`e2e/blue-flame-storefront.spec.ts` verifies the header entrypoint, promo gate, promo video path, storefront merchandise panes, external link, and Neon Green Triangle Electric Guitar visibility.