# Courier availability, live tracking, and proof photos — design

Date: 2026-11-29
Scope: Flutter `F:\DariNoStudio\city_courierapp`, Laravel `C:\laragon\www\City-Courier-web`

## Intent and why

Courier must receive orders only when available. OFFLINE couriers must not receive offers or offer notifications. Customer must see package journey and proof photos directly in the Live Tracking timeline. Existing behavior must survive; this is hardening and integration, not a rebuild.

## Goals

- Backend stays the source of truth for courier availability.
- `assigned` accepts stay blocked when a courier has an active order or is OFFLINE/BUSY.
- OFFLINE couriers stay out of distribution and cannot accept stale offers.
- After completion or lawful cancellation, availability follows the courier's last explicit choice.
- Timeline shows real `pickup_proof` and `delivery_proof` photos at the matching stages.
- Proof uploads validated by backend; failed upload never produces fake documentation or a completed order.
- Existing tracking, ordering, payment, auth, and notification flows keep working.

## Non-goals

- No new push transport (FCM/Pusher). The project has offer gating but no sender; adding transport is separate work.
- No second tracking system, no duplicate photo table, no new migration.
- No route/ETA computation engine. Use stored `estimated_delivery`.
- No assigned-courier photo card in timeline. That card was removed at user request.

## Constraints

- Laravel 13.5, PHP 8.3, Sanctum auth. `orders.status` is an enum. `couriers.work_status` is a string.
- Flutter polls tracking every 10 s, courier location every 30 s, active order every 15 s. No WebSocket.
- Proof photos already live in `orders.pickup_photo` and `orders.delivery_photo` on the `public` disk, under `orders/pickup` and `orders/delivery`.
- `Order` appends `pickup_photo_url` / `delivery_photo_url`; `TrackingModel` already parses `deliveryProofPhotoUrl`.
- `TrackingTimelineItem` has no photo field yet.
- Delivery proof is already required in two Flutter confirmation screens; backend does not require it.

## Approaches

**A — Harden existing structures (chosen).** Extend timeline payload with photo metadata read from existing order columns. Add backend validation and proof requirement. Add pickup/delivery proof cards in the existing timeline renderer. Keep `GET /shipments/{number}/tracking` and `POST /update-status-order` contracts compatible. No migration, no new table, low regression risk.

**B — New `proof_photos` table and dedicated upload endpoints (rejected).** Cleaner data model, but duplicates existing order photo columns, requires migration, breaks current API contract, and touches more surfaces than the request needs.

## Decided design

### Backend

1. `app/Services/TrackingService.php` — in `getTrackingData()`, map `shipment_logs` entries to include proof metadata when a real photo exists:
   - `picked_up` → `pickup_photo`, `photo_type: pickup_proof`, `photo_taken_at: orders.picked_up_at`.
   - `delivered` → `delivery_photo`, `photo_type: delivery_proof`, `photo_taken_at: orders.delivered_at`.
   - `photo_url` uses `url('storage/'.$path)` unless path is already absolute.
   - No `photo_description` key: no stored description column exists. Never synthesize a caption or placeholder image.
   - Add keys only when photo path is non-empty. Existing timeline keys stay unchanged.
2. `app/Http/Controllers/Api/OrderController.php::updateStatus()` —
   - Validate `photo` as `nullable|file|image|mimes:jpeg,jpg,png,webp|max:5120`. No config key exists; 5120 KB matches `CourierController.php:630`.
   - For `delivered`, require a photo when the order has no stored `delivery_photo`; return 422 `delivery_proof_required` and leave status unchanged.
   - For `picked_up`, photo stays optional.
   - If the stage photo already exists, keep the first photo. No duplicate rows or columns; no silent overwrite on retry.
   - Store the file inside the existing DB transaction. Any storage exception rolls back status changes and returns an error; never mark Completed on upload failure. Delete a stored file if the DB write fails after `store()`, to avoid orphans.
3. `app/Services/CourierAvailabilityService.php` —
   - Keep active order → effective `on_delivery`.
   - Stop persisting `on_delivery` into `couriers.work_status`. Preserve the courier's last explicit `online`/`busy`/`offline` choice so availability returns to that choice after completion or lawful cancellation.
   - Keep manual `busy` until the courier changes it or a new active order makes it effectively `on_delivery`.
   - Confirmed gap: `syncPersistedStatus()` currently writes `on_delivery` (`CourierAvailabilityService.php:190-203`), `CourierController.php:158,218-232` accepts/stores it, and `Courier.php:79-91` observer can also write it. All three must stop persisting `on_delivery`.
4. `public/docs/openapi.yaml` — update stale `OrderStatus`, courier status enum, `update-status-order` photo rules, and timeline entry schema.
5. Tests — update `tests/Feature/CourierAvailabilityTest.php` for last-choice behavior; add `tests/Feature/ProofPhotoTrackingTest.php` for timeline photo fields, upload validation, required delivery proof, and failed-upload rollback.

### Flutter

1. `lib/models/shipping/tracking_model.dart` — extend `TrackingTimelineItem` with `photoUrl`, `photoType`, `photoTakenAt`; parse from the new backend keys. Keep old JSON shapes working.
2. `lib/screens/home/tracking/tracking_detail_screen.dart` —
   - `_buildTimelineMedia()` uses `item.photoUrl` first, then the existing top-level `deliveryProofPhotoUrl` fallback for backward compatibility.
   - `picked_up` / `pickedUp` → pickup proof card, title `Foto Bukti Penjemputan`, type label `Bukti Penjemputan`.
   - `delivered` / `received` → delivery proof card, keep existing title `Foto Bukti Penerimaan`, type label `Bukti Pengantaran`.
   - Card shows documentation time (`photoTakenAt` else timeline time) and description when present.
   - Missing photo → the existing missing card with text `Foto bukti belum tersedia`.
   - No media for other statuses; no assigned-courier photo card.
   - Show stored `estimatedDelivery` near current status when present, reusing the ETA pattern in `tracking_bottom_sheet.dart:69-72`.
3. `lib/screens/courier/ci_word/delivery/driver_delivery_flow_screen.dart` — surface upload/capture failure and keep state unchanged on failed `picked_up` upload. Photo remains optional.
4. Tests — extend `test/tracking_detail_screen_test.dart` for pickup proof card, missing-proof message, ETA, and absence of assigned-courier card. Keep existing delivery proof preview test.

## What stays untouched

- Customer order flow, payment, auth, WhatsApp notification service.
- `GET /orders/available` eligibility gating and admin auto-assign logic.
- Polling intervals and map widget.
- Existing photo paths and historical orders.

## Builder-check results

- No questions need the human partner.
- Settled calls: upload limit 5120 KB; no `photo_description`; keep first proof on retry; ETA near status; delete stored file on DB failure; exact missing-proof text.
- Confirmed availability persistence gap in three backend locations.

## Left to implementer

- Run Flutter tests and Laravel feature tests; report failures honestly.
