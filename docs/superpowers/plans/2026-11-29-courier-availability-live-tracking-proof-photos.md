# Courier Availability and Proof Photos Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Keep courier availability authoritative in Laravel and show real pickup/delivery proof photos in the Flutter live-tracking timeline.

**Architecture:** Extend the existing tracking payload with photo metadata derived from `orders.pickup_photo` and `orders.delivery_photo`. Add upload validation and proof requirements in the existing `update-status-order` endpoint. Stop persisting system-derived `on_delivery`, so completion restores the courier's last explicit choice. Flutter parses the new timeline keys and renders proof cards in the existing timeline. No migration, no new table, no new endpoint.

**Tech Stack:** Laravel 13.5 / PHP 8.3 / Sanctum / SQLite tests; Flutter / Dart widget tests.

**Spec:** `docs/superpowers/specs/2026-11-29-courier-availability-live-tracking-proof-photos-design.md`

## Global Constraints

- Laravel root: `C:\laragon\www\City-Courier-web`. Flutter root: `F:\DariNoStudio\city_courierapp`.
- Upload validation: `nullable|file|image|mimes:jpeg,jpg,png,webp|max:5120`.
- Missing proof text in Flutter: `Foto bukti belum tersedia`.
- No migration. No new table. No duplicate tracking system.
- Do not re-add `assigned_courier_photo_card`.
- Keep existing routes, auth, payment, WhatsApp notification, and polling behavior.
- Commit only files named in each task; the working tree already contains unrelated user changes.

## Review Focus

- Stale offer after OFFLINE — `CourierAvailabilityTest::offline blocks offers, accept and push` (Task 3 re-check).
- Two simultaneous accepts — `CourierAvailabilityTest::atomic locking prevents double accept` (Task 3 re-check).
- `delivered` without proof photo — `ProofPhotoTrackingTest::delivered_without_photo_returns_422_and_keeps_status` (Task 2).
- Non-image or oversized upload — `ProofPhotoTrackingTest::delivered_rejects_non_image_photo` (Task 2).
- Proof belonging to another order — `ProofPhotoTrackingTest::timeline_includes_only_own_order_proof` (Task 1).
- Missing photo in customer timeline — `tracking_detail_screen_test` missing-proof assertion (Task 6).
- Manual `on_delivery` request while active order — `CourierAvailabilityTest::manual_on_delivery_is_effective_not_persisted` (Task 3).

---

### Task 1: Backend timeline proof metadata

**Files:**

- Modify: `C:\laragon\www\City-Courier-web\app\Services\TrackingService.php:178-188`
- Test: `C:\laragon\www\City-Courier-web\tests\Feature\ProofPhotoTrackingTest.php`

**Interfaces:**

- Consumes: `Order::pickup_photo`, `Order::delivery_photo`, `Order::picked_up_at`, `Order::delivered_at`; `$pairedOrder` already resolved in `getTrackingData()`.
- Produces: timeline keys `photo_url`, `photo_type` (`pickup_proof` / `delivery_proof`), `photo_taken_at` (ISO-8601). Keys absent when no photo.

- [ ] **Step 1: Create `tests/Feature/ProofPhotoTrackingTest.php` with setUp cloned from `tests/Feature/CourierAvailabilityTest.php:23-121` (including `Tests\Traits\CreatesPaymentWalletSchema`) and private helpers `createCourier()` and `createOrderWithShipment()` cloned from `:122-...`. Write two failing tests: `timeline_includes_proof_metadata_for_picked_up_and_delivered` and `timeline_includes_only_own_order_proof`.

Test 1 assertions: create one order with `pickup_photo = 'orders/pickup/a.jpg'`, `picked_up_at` set, `delivery_photo = 'orders/delivery/b.jpg'`, `delivered_at` set; create matching `shipment_logs` rows with statuses `picked_up` and `delivered`; call `GET /api/shipments/{number}/tracking` (or `TrackingService::getTrackingData()` directly); assert `timeline[0]['photo_type'] === 'pickup_proof'`, `timeline[0]['photo_url'] === url('storage/orders/pickup/a.jpg')`, `timeline[0]['photo_taken_at']` non-null, and the same for `timeline[1]` with `delivery_proof`.

Test 2 assertions: create two orders with different photos and two shipments; fetch tracking for shipment A; assert no timeline photo URL equals shipment B's photo path.**

- [ ] **Step 2: Run tests to verify they fail**

Run: `php artisan test --filter=ProofPhotoTrackingTest`
Expected: FAIL — undefined array key `photo_type`.

- [ ] **Step 3: Implement timeline mapping in `TrackingService.php:178-188`**

For a `picked_up` log use the paired order's `pickup_photo`; for `delivered` use `delivery_photo`. Build `photo_url` with `url('storage/'.$path)` unless path starts with `http`. Use the matching order timestamp for `photo_taken_at`. Add keys only when path is non-empty. Do not add captions or placeholder values.

- [ ] **Step 4: Run the whole new test file**

Run: `php artisan test --filter=ProofPhotoTrackingTest`
Expected: PASS, 2 tests.

- [ ] **Step 5: Commit**

```bash
cd C:/laragon/www/City-Courier-web
git add app/Services/TrackingService.php tests/Feature/ProofPhotoTrackingTest.php
git commit -m "feat: expose proof photo metadata in tracking timeline"
```

---

### Task 2: Backend proof upload validation and completion gate

**Files:**

- Modify: `C:\laragon\www\City-Courier-web\app\Http\Controllers\Api\OrderController.php:177-186,383-415`
- Modify: `C:\laragon\www\City-Courier-web\tests\Feature\CourierAvailabilityTest.php` (delivered calls must attach a photo)
- Test: `C:\laragon\www\City-Courier-web\tests\Feature\ProofPhotoTrackingTest.php`

**Interfaces:**

- Consumes: existing `updateStatus(Request $request)` endpoint `POST /api/update-status-order` with multipart `photo`.
- Produces: 422 `delivery_proof_required` when no stored proof; first-proof-wins on retry.

- [ ] **Step 1: Write failing tests in `ProofPhotoTrackingTest.php`**

`delivered_without_photo_returns_422_and_keeps_status`: assign order to courier, post `status=delivered` without photo, assert 422, `error_code === 'delivery_proof_required'`, `$order->fresh()->status !== 'delivered'`.

`delivered_rejects_non_image_photo`: post `status=delivered` with `UploadedFile::fake()->create('proof.txt', 10, 'text/plain')`, assert 422 with `errors.photo`.

`delivered_with_valid_photo_stores_file_and_completes`: `Storage::fake('public')`, post `UploadedFile::fake()->image('proof.jpg', 100, 100)`, assert 200, `Storage::disk('public')->exists($order->fresh()->delivery_photo)`, status `delivered`.

`picked_up_retry_keeps_first_photo`: `Storage::fake('public')`, post `picked_up` with image A, then with image B; assert `delivery_photo` unchanged and only one file exists under `orders/pickup`.

- [ ] **Step 2: Run tests to verify they fail**

Run: `php artisan test --filter=ProofPhotoTrackingTest`
Expected: FAIL — delivered succeeds without photo; no validation error.

- [ ] **Step 3: Update `OrderController::updateStatus()`**

Add `photo` validation rule from Global Constraints. In the `delivered` branch, before writing status, require `hasFile('photo')` when `delivery_photo` is empty; return 422 `delivery_proof_required` otherwise. In `picked_up` and `delivered`, skip storing when the stage photo already exists. Store only inside the existing DB transaction. On storage exception, delete the stored file if created, roll back, and return 500 without status change.

- [ ] **Step 4: Update existing delivered calls in `CourierAvailabilityTest.php`**

Every test that posts `status=delivered` must call `Storage::fake('public')` in setUp and attach `UploadedFile::fake()->image('proof.jpg')`. Do not change any other assertion.

- [ ] **Step 5: Run tests**

Run: `php artisan test --filter=ProofPhotoTrackingTest`
Expected: PASS, 6 tests.
Run: `php artisan test --filter=CourierAvailabilityTest`
Expected: PASS, all tests.

- [ ] **Step 6: Commit**

```bash
cd C:/laragon/www/City-Courier-web
git add app/Http/Controllers/Api/OrderController.php tests/Feature/ProofPhotoTrackingTest.php tests/Feature/CourierAvailabilityTest.php
git commit -m "feat: validate and require delivery proof photo"
```

---

### Task 3: Backend availability restores last courier choice

**Files:**

- Modify: `C:\laragon\www\City-Courier-web\app\Services\CourierAvailabilityService.php:39-60,184-207`
- Modify: `C:\laragon\www\City-Courier-web\app\Http\Controllers\Api\CourierController.php:155-240`
- Modify: `C:\laragon\www\City-Courier-web\app\Models\Courier.php:79-97`
- Test: `C:\laragon\www\City-Courier-web\tests\Feature\CourierAvailabilityTest.php`

**Interfaces:**

- Consumes: `Courier::STATUS_ONLINE`, `STATUS_OFFLINE`, `STATUS_BUSY`, `STATUS_ON_DELIVERY`; `Order::ACTIVE_STATUSES`.
- Produces: effective `on_delivery` while an active order exists; persisted `work_status` unchanged by active order or completion.

- [ ] **Step 1: Write failing tests in `CourierAvailabilityTest.php`**

`manual_on_delivery_is_effective_not_persisted`: courier online/idle posts `PUT /api/courier/status` with `status=on_delivery`; assert 200, snapshot `work_status === 'on_delivery'`, `$courier->fresh()->work_status === 'online'`.

`completion_restores_last_explicit_busy_choice`: set `work_status=busy`, accept an order, post `picked_up`, `delivering`, `delivered` with valid photo; assert `work_status === 'busy'` after each and `can_accept_orders === false` while active.

`offline_still_blocks_stale_offer_accept`: courier offline, pending order, post `status=assigned`; assert 409 `courier_offline` and order still `pending`.

- [ ] **Step 2: Run tests to verify they fail**

Run: `php artisan test --filter=CourierAvailabilityTest`
Expected: FAIL on the two persistence tests.

- [ ] **Step 3: Implement persistence change**

In `CourierAvailabilityService::syncPersistedStatus()`, never write `STATUS_ON_DELIVERY` to `work_status`; return the courier unchanged when that would be the target. In `CourierController::updateStatus()`, accept `on_delivery` as an idempotent request while active but do not store it; store only `online`, `offline`, `busy` and set `is_active` only for `online`. In `Courier::booted()` updating hook, never write `STATUS_ON_DELIVERY`; keep the prior `work_status` when `is_active` becomes true.

- [ ] **Step 4: Run full availability suite**

Run: `php artisan test --filter=CourierAvailabilityTest`
Expected: PASS, all tests including existing stale-offer and atomic-lock tests.

- [ ] **Step 5: Commit**

```bash
cd C:/laragon/www/City-Courier-web
git add app/Services/CourierAvailabilityService.php app/Http/Controllers/Api/CourierController.php app/Models/Courier.php tests/Feature/CourierAvailabilityTest.php
git commit -m "fix: restore courier last availability choice after delivery"
```

---

### Task 4: Update OpenAPI contract

**Files:**

- Modify: `C:\laragon\www\City-Courier-web\public\docs\openapi.yaml` (courier status enum near `:1196-1288`; `update-status-order` photo rule near `:585-621`; `OrderStatus` near `:3601-3610`; `TimelineEntry` near `:3860-3882`)

**Interfaces:**

- Consumes: payload keys from Tasks 1-3.
- Produces: documentation only.

- [ ] **Step 1: Update docs**

Courier status enum: `online, offline, busy, on_delivery`, with note that `on_delivery` is system-derived and not stored. `update-status-order`: document `photo` as `nullable|file|image|mimes:jpeg,jpg,png,webp|max:5120`, required for `delivered` when no existing proof; add error `delivery_proof_required`. `OrderStatus`: add `picked_up`. `TimelineEntry`: add nullable `photo_url`, `photo_type`, `photo_taken_at`.

- [ ] **Step 2: Verify YAML parses**

Run: `php -r "require 'vendor/autoload.php'; Symfony\Component\Yaml\Yaml::parseFile('public/docs/openapi.yaml'); echo 'OK';"`
Expected: `OK`.

- [ ] **Step 3: Commit**

```bash
cd C:/laragon/www/City-Courier-web
git add public/docs/openapi.yaml
git commit -m "docs: sync OpenAPI with proof photo and availability behavior"
```

---

### Task 5: Flutter timeline model photo fields

**Files:**

- Modify: `F:\DariNoStudio\city_courierapp\lib\models\shipping\tracking_model.dart:760-796`
- Test: `F:\DariNoStudio\city_courierapp\test\tracking_timeline_item_test.dart`

**Interfaces:**

- Consumes: JSON keys from Task 1.
- Produces: `TrackingTimelineItem.photoUrl`, `photoType`, `photoTakenAt` used by Task 6.

- [ ] **Step 1: Write failing test**

Create `test/tracking_timeline_item_test.dart`. Test `parses_proof_photo_fields`: parse `{'status':'picked_up','photo_url':'https://example.test/a.jpg','photo_type':'pickup_proof','photo_taken_at':'2026-11-29T10:00:00Z'}`; assert fields equal expected and `photoTakenAt` is local time. Test `tolerates_missing_photo_fields`: parse `{'status':'delivered'}`; assert all three fields null.

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/tracking_timeline_item_test.dart`
Expected: FAIL — no such getters.

- [ ] **Step 3: Implement fields**

Add final nullable fields `String? photoUrl`, `String? photoType`, `DateTime? photoTakenAt` to `TrackingTimelineItem`; parse from JSON keys `photo_url`, `photo_type`, `photo_taken_at` with the same date helper as `createdAt`.

- [ ] **Step 4: Run test**

Run: `flutter test test/tracking_timeline_item_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
cd F:/DariNoStudio/city_courierapp
git add lib/models/shipping/tracking_model.dart test/tracking_timeline_item_test.dart
git commit -m "feat: parse proof photo fields in tracking timeline"
```

---

### Task 6: Flutter proof cards in tracking timeline

**Files:**

- Modify: `F:\DariNoStudio\city_courierapp\lib\screens\home\tracking\tracking_detail_screen.dart:2959-2980` and `_buildTimelinePhotoCard` near `:3066-3166`
- Test: `F:\DariNoStudio\city_courierapp\test\tracking_detail_screen_test.dart`

**Interfaces:**

- Consumes: `TrackingTimelineItem.photoUrl/photoType/photoTakenAt` from Task 5; existing `_buildTimelinePhotoCard(String rawUrl, {required Key key, required String title, required String description})` and `_buildMissingTimelinePhotoCard`.
- Produces: keys `pickup_proof_photo_card` and `delivery_proof_photo_card`.

- [ ] **Step 1: Write failing widget tests**

`pickup_proof_shows_on_picked_up_timeline_item`: pump `TrackingDetailScreen` with `timeline` entry `status: picked_up` and `photo_url`, assert `find.byKey(const Key('pickup_proof_photo_card'))` finds one, `find.text('Foto Bukti Penjemputan')` finds one, `find.text('Bukti Penjemputan')` finds one.

`delivery_proof_uses_timeline_photo_url`: timeline `delivered` with `photo_url`, assert `delivery_proof_photo_card` finds one.

`missing_proof_shows_exact_message`: timeline `picked_up` with no photo, assert `find.text('Foto bukti belum tersedia')` finds one.

Keep existing assertion that `assigned_courier_photo_card` finds nothing.

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/tracking_detail_screen_test.dart`
Expected: FAIL on new proofs.

- [ ] **Step 3: Implement timeline media**

In `_buildTimelineMedia()`, choose `item.photoUrl` first, then `_tracking?.deliveryProofPhotoUrl` as fallback for `delivered`/`received` only. Map `picked_up` / `pickedUp` to key `pickup_proof_photo_card`, title `Foto Bukti Penjemputan`, type label `Bukti Penjemputan`. Map `delivered` / `received` to existing key and title. When no photo, show `_buildMissingTimelinePhotoCard` with exact text `Foto bukti belum tersedia`. Add optional named params `String? photoType` and `DateTime? documentedAt` to `_buildTimelinePhotoCard`; render them as small text under the description when provided. No card for other statuses.

- [ ] **Step 4: Run the file tests**

Run: `flutter test test/tracking_detail_screen_test.dart`
Expected: PASS, all tests including existing delivery proof preview test.

- [ ] **Step 5: Commit**

```bash
cd F:/DariNoStudio/city_courierapp
git add lib/screens/home/tracking/tracking_detail_screen.dart test/tracking_detail_screen_test.dart
git commit -m "feat: show pickup and delivery proof in tracking timeline"
```

---

### Task 7: Flutter ETA display

**Files:**

- Modify: `F:\DariNoStudio\city_courierapp\lib\screens\home\tracking\tracking_detail_screen.dart:1924`
- Test: `F:\DariNoStudio\city_courierapp\test\tracking_detail_screen_test.dart`

**Interfaces:**

- Consumes: `TrackingModel.estimatedDelivery` (already parsed at `:195` and `:421`).
- Produces: `Key('tracking_eta_text')`.

- [ ] **Step 1: Write failing widget tests**

`eta_shown_when_available`: pump tracking data with `estimated_delivery: '2026-11-29T12:00:00Z'`, assert `find.byKey(const Key('tracking_eta_text'))` finds one.

`eta_hidden_when_missing`: pump tracking data without `estimated_delivery`, assert finds nothing.

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/tracking_detail_screen_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement ETA text**

Below the status chip at `:1924`, add a `Text` with `key: const Key('tracking_eta_text')` when `_tracking?.estimatedDelivery != null`, formatted `d MMM yyyy, HH:mm` with prefix `Estimasi tiba:`. Use existing `DateFormat` import and orange accent color.

- [ ] **Step 4: Run tests**

Run: `flutter test test/tracking_detail_screen_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
cd F:/DariNoStudio/city_courierapp
git add lib/screens/home/tracking/tracking_detail_screen.dart test/tracking_detail_screen_test.dart
git commit -m "feat: show estimated arrival in live tracking"
```

---

## Final verification (after all tasks)

- Flutter: `flutter analyze lib test` — expect no errors; existing `curly_braces_in_flow_control_structures` infos may remain.
- Flutter: `flutter test` — expect all pass.
- Laravel: `php artisan test` — expect all pass.
- Integration: `GET /api/shipments/{number}/tracking` returns timeline photo keys for a completed order with real proofs; no fabricated data.
- Security: customer A cannot read proof of customer B's order; courier cannot upload proof for another courier's order.
