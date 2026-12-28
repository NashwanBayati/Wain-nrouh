# Outing planner (next release; review first)

- Mood picker, city, cuisine, declared per-person IQD budget, favorite-aware shortlist, visitor ratings, open-now check, opt-in GPS. Demo, expired and blocked venues are excluded. Unknown hours/budget/coordinates never satisfy a required filter.
- 5/10/15/20 minute bands are disclosed estimates based on straight-line distance at 20 km/h, not road travel times. To make them actual road ETAs, choose a licensed routing API, confirm its pricing and coverage in Iraq, and run routing only on user request. No new external service or billing activated.
- Owner submission adds mood tags and estimated average per-person price; venue coordinates are explicitly captured separately from the discover location. Existing listing fields and historical landmarks remain intact.
- Six rating aspects are authenticated and validated, legacy overall-star documents remain supported. Existing comments allow visitor experiences. Next: moderated visitor photographs (private staging, admin approval, report/delete and account deletion cleanup); do not introduce unmoderated public image URLs. Restaurant/food photos continue to use actual provided photos, not artificial venue images.
- Five private outing lists, scoped by device+account. Sync between devices is not yet implemented. Real city/venue data must be published before recommendations can appear; unknown data remains unknown.
- Do not merge or publish to Google Play while the 1.0.0 closed test runs without owner approval; test web build and emulator rules first, then preview and review.
