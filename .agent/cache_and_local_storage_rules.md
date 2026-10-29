# Cache Layer & Local Storage Architecture Rules

This document defines the shared local-cache contract for the application. It
is provider-neutral and applies whether the cache is currently implemented in
the app or later provided by `backend_sdk`.

The current scope is local cache only. Firebase realtime synchronization and
provider-specific cache strategies belong to their specialized rule files.

---

## 1. Core Principle

Caching is a centralized data-access infrastructure layer.

The allowed feature flow is:

```text
UI
 ↓
Cubit
 ↓
Repository
 ↓
CacheDataSource
 ↓
CacheManager / CacheHelper
 ↓
SharedPreferences or another local storage implementation
```

Rules:

- UI must not access local storage directly.
- Cubits must not access `SharedPreferences`, `CacheHelper`, or `CacheManager`
  for feature persistence.
- A Repository may coordinate a CacheDataSource with remote DataSources and
  decide cache-first, remote-first, fallback, refresh, and synchronization
  behavior.
- A DataSource must not emit Cubit states, show UI feedback, or navigate.
- Do not create cache infrastructure for a feature that does not need
  persistent local data.

---

## 2. Current Core Cache Location

The current implementation lives in:

```text
lib/core/network/
└── cache/
    ├── cache_helper.dart
    ├── cache_keys.dart
    └── cache_manager.dart
```

`lib/core/network/network.dart` exports the cache parts, and dependency
injection registers the shared `SharedPreferences` instance.

This location is an application implementation detail. Feature code should
depend on the local DataSource contract rather than importing these concrete
classes directly.

---

## 3. CacheHelper Responsibility

`CacheHelper` is the low-level storage adapter. It is responsible only for
primitive storage operations and safe access to the registered storage
instance.

It may provide operations such as:

```dart
setString()
getString()
insertInt()
getInt()
insertDouble()
getDouble()
insertBool()
getBool()
removeItem()
clearCache()
```

Rules:

- Keep primitive reads and writes inside `CacheHelper`.
- Do not put feature models, repositories, Cubit states, or UI concerns in
  `CacheHelper`.
- Do not create multiple storage instances in different features.
- Cache operations must fail safely and return the project-approved fallback
  (`null`, `false`, or an empty value as appropriate).
- Do not silently hide a failure when the caller needs to distinguish a failed
  write from a successful write; preserve the existing result contract.

---

## 4. CacheManager Responsibility

`CacheManager` is the high-level application cache facade. It may own shared
application data such as the authenticated user, selected language, or recent
searches.

It is responsible for:

- model serialization and deserialization for shared app-level cache entries;
- calling the low-level storage adapter;
- exposing typed reads and writes;
- removing or clearing entries according to the app session policy.

Rules:

- Keep JSON encoding/decoding out of UI, Cubits, and Repositories.
- Do not make the shared Core `CacheManager` depend on feature-specific
  models.
- Feature-specific cache behavior belongs in that feature's CacheDataSource,
  even when it delegates to `CacheManager` and `CacheHelper`.
- A feature may get a dedicated cache manager only when the feature actually
  needs a reusable cache API; do not add wrappers without a real need.

The current app-level methods in `CacheManager` are not automatically the
contract for the future SDK. They may contain app-owned types such as
`UserModel` or language enums.

---

## 5. Cache Keys

Keep keys centralized and stable.

```text
Shared application keys
    → core/network/cache/cache_keys.dart

Feature-specific keys
    → feature CacheDataSource or its feature cache-key file
```

Rules:

- Never scatter raw cache-key strings throughout Cubits, Repositories, or UI.
- Use a clear namespace for feature keys to avoid collisions, for example
  `products.items` or `products.items.v1`.
- A key change is a data migration decision, not a casual rename.
- Keep account-scoped keys distinguishable from global keys.
- Do not place every future feature key into the shared Core key file.

---

## 6. Cache DataSource Boundary

When a feature uses persistent cache, create only the required local contract
and implementation:

```text
view/{feature}/data/
└── datasource/
    ├── {feature}_local_data_source.dart
    └── {feature}_cache_data_source.dart
```

Use the naming convention already defined by
`repository_and_datasource_rules.md`. The exact files depend on the feature;
do not create unused API, Supabase, or cache implementations.

Example:

```dart
abstract interface class ProductsLocalDataSource {
  Future<List<ProductModel>?> readProducts();
  Future<void> writeProducts(List<ProductModel> products);
  Future<void> clearProducts();
}
```

```dart
class ProductsCacheDataSource implements ProductsLocalDataSource {
  // Uses CacheManager / CacheHelper internally.
}
```

Rules:

- The DataSource owns cache-specific mapping and storage calls.
- The Repository owns cache strategy and coordination with remote sources.
- The Cubit sees Repository contracts only.
- API, Supabase, and Cache DataSources should expose the same feature model
  type when they represent the same data.
- Do not force remote response wrappers onto local cache operations.

---

## 7. Data Semantics: Missing, Empty, and Corrupt Data

Cache reads must preserve the difference between:

```text
null        → no cached value / not loaded
empty list  → cached successfully and contains no items
non-empty   → cached data is available
```

Rules:

- Use nullable cached collections when the caller needs to distinguish
  "missing" from "loaded but empty".
- A malformed or incompatible payload must be treated as a cache miss after
  safe logging; it must not crash the feature.
- Do not expose partially decoded or invalid models to the UI.
- If corruption is detected, remove or quarantine the affected entry when
  safe, then allow the Repository to choose a remote recovery path.
- Cache fallback must not turn stale or invalid data into a successful remote
  request result.

---

## 8. Versioning, Expiry, and Invalidation

Every feature that needs versioning, expiry, or invalidation must define it in
its DataSource/Repository contract instead of relying on undocumented global
behavior.

Possible metadata includes:

- schema/version number;
- saved-at timestamp;
- account or scope identifier;
- synchronization marker;
- expiry or invalidation marker.

Rules:

- Do not add expiry to every cache entry by default.
- A Repository must decide whether stale data is usable, refreshable, or a
  hard miss for its feature.
- Updating or deleting remote data must invalidate or update the relevant
  local entry according to that feature's contract.
- Large payloads and sync metadata should use separate keys when incremental
  synchronization is involved.
- A no-change synchronization must not rewrite an unchanged full payload.

---

## 9. Account and Session Boundaries

Global preferences such as language may survive account changes. Protected
feature data must not leak between accounts.

Rules:

- Identify account-scoped cache entries explicitly.
- On logout or account switch, clear the previous account's persisted cache
  and in-memory feature data according to the session policy.
- Clear account-scoped synchronization markers together with their data.
- The next account must not reuse the previous account's cached payload or
  sync marker.
- Do not clear unrelated global preferences unless the product policy requires
  it.
- Session cleanup belongs to the session/cache infrastructure, not individual
  page widgets.

---

## 10. Future Migration to `backend_sdk`

`CacheManager` and `CacheHelper` may later move into `backend_sdk`, but the
application must not assume SDK cache APIs before they exist.

Until then:

- continue using the current Core implementation;
- keep CacheDataSource contracts independent of `SharedPreferences`;
- do not import `backend_sdk` cache types into Cubits or Repositories;
- do not duplicate cache implementations in features;
- keep model and repository contracts stable.

When the SDK implementation becomes available, replace or adapt the concrete
DataSource implementation behind the existing contract. The migration should
not require changing Cubit state handling or Repository consumers merely
because storage moved from Core to the package.

The SDK should provide provider-neutral storage capabilities. App-specific
types such as `UserModel`, feature cache keys, and product policy remain owned
by the application or its feature DataSources.

---

## 11. Forbidden Patterns

- `SharedPreferences` access from UI, Cubits, or Repositories.
- `CacheHelper` or `CacheManager` calls from feature Cubits.
- Manual `jsonEncode`/`jsonDecode` in UI or Cubits.
- Raw cache-key strings scattered across the project.
- Feature-specific models inside the shared low-level `CacheHelper`.
- A CacheDataSource that emits states or shows toasts.
- A Repository that blindly returns cache as fresh remote success.
- Clearing all storage when only one account-scoped feature must be reset.
- Creating API, Supabase, Cache, Firebase, or wrapper files that the feature
  does not require.

---

## 12. Verification Checklist

Before adding or changing feature cache:

- [ ] Confirm that persistent cache is actually required.
- [ ] Read the Repository/DataSource rules and create only needed contracts.
- [ ] Keep primitive storage in `CacheHelper`.
- [ ] Keep shared app-level models in `CacheManager`.
- [ ] Keep feature mapping and feature keys in the CacheDataSource boundary.
- [ ] Keep cache strategy in the Repository.
- [ ] Preserve `null` versus empty semantics.
- [ ] Define corruption, version, expiry, and invalidation behavior when
      applicable.
- [ ] Define account scope and cleanup behavior for protected data.
- [ ] Verify that API, Supabase, and Cache return compatible model contracts.
- [ ] Keep the implementation replaceable when cache moves to `backend_sdk`.
- [ ] Add tests for cache hit, miss, empty data, malformed data, cleanup, and
      any refresh/fallback policy that the feature implements.
