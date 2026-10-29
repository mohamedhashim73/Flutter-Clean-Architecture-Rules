# Models, Entities & Classes Architecture Rules

This document defines how data models, response models, UI entities, plain
classes, and shared contracts are classified, named, implemented, and placed
in the project.

It follows the current Base project conventions:

- API and Supabase integrations use `backend_sdk` where applicable.
- Local cache uses the Core cache infrastructure through DataSources.
- JSON value extraction uses the project's local parsing utilities.
- Shared contracts are reused instead of being re-created in features.
- Each independent public class has its own file.

State-management rules belong in `cubit_states_architecture.md`. API rules
belong in `rest_api_sdk_rules.md`. Repository and DataSource boundaries belong
in `repository_and_datasource_rules.md`.

---

## 1. Class Responsibility Categories

Before creating a class, classify its responsibility:

| Responsibility | Class type |
|---|---|
| Backend, API, Supabase, or cache data | Data Model |
| API response envelope or pagination wrapper | Response Model |
| UI-only structured presentation data | Entity / ViewData |
| Service, helper, manager, configuration, or algorithm | Plain Class |
| Reusable behavior contract | Interface / Abstract Contract |
| Request or feature state | State class; follow Cubit rules |

Do not force every class to behave like a Model. A class should have one clear
architectural responsibility.

---

## 2. File and Naming Rules

Every independent public class must be declared in its own file.

Examples:

```text
product_model.dart          → ProductModel
products_response_model.dart → ProductsResponseModel
product_entity.dart         → ProductEntity
products_repository.dart    → ProductsRepository
```

Rules:

- Use `snake_case.dart` file names.
- Use a matching suffix for the responsibility:
  - `*_model.dart`
  - `*_response_model.dart`
  - `*_entity.dart`
  - `*_repository.dart`
  - `*_data_source.dart`
  - `*_cubit.dart`
- Keep each independent interface and implementation in a separate file.
- Do not put unrelated Models, Entities, or configuration classes together.
- A utility file may contain related top-level functions and extensions when
  that is the utility's single responsibility; it is not a collection of
  independent public classes.
- Private implementation details may remain beside their owner only when they
  are not reusable outside that file.

---

## 3. Model Ownership and Folder Placement

### 3.1 Shared Models

Shared models belong under:

```text
lib/model/base/
lib/model/domain/
```

Use `model/base/` for provider-neutral reusable contracts and structures, such
as shared request or response concepts that are not already supplied by the
SDK.

Use `model/domain/` for a genuinely shared business model used by multiple
features.

Do not place a model in the shared directory merely because it is convenient.

### 3.2 Feature Models

Feature-specific models belong under:

```text
lib/view/{feature}/data/models/
```

Examples include a product model used only by the products feature or a
feature-specific response envelope.

Move a model to `model/domain/` only when multiple features truly share its
meaning and contract. Avoid direct dependencies between unrelated features.

### 3.3 Core Models

Core may contain provider-neutral infrastructure models only when they are
used across the application or by shared services. Do not put feature data in
`core/` just because it is reused by one widget.

The same ownership rule applies to models used by API, Supabase, and Cache:
the model belongs to the feature or shared domain, while each DataSource owns
source-specific mapping.

---

## 4. Data Models

Data Models represent data that can come from or be persisted to an external
source, including:

- REST API responses;
- Supabase results;
- local cache payloads;
- shared persisted application data;
- backend-neutral domain data that has a stable serialized representation.

Class and file names use the `Model` suffix:

```text
UserModel       → user_model.dart
ProductModel    → product_model.dart
AddressModel    → address_model.dart
```

### 4.1 Data Model Contract

A serialized Data Model normally provides:

- immutable `final` fields;
- a `const` constructor when possible;
- `fromJson` for deserialization;
- `toJson` for serialization;
- `copyWith` when the model is updated, merged, or partially edited;
- value equality when the model is compared as a value or stored in states.

Do not add methods that the model does not need. In particular:

- `copyWith` is not mandatory for an immutable model that is never copied;
- `Equatable` is not mandatory when identity or another equality strategy is
  intentionally used;
- UI methods and widget properties do not belong in a Data Model.

For new serialized models, prefer this project convention:

```dart
factory ProductModel.fromJson(Map<String, dynamic> json) { ... }

Map<String, dynamic> toJson() { ... }
```

Existing models may be migrated gradually if they currently expose `toJson` as
a getter. Do not break consumers merely to rename the accessor without a
planned migration.

### 4.2 Equality

Use the project's existing `Equatable` dependency and import conventions when
value equality is needed. Do not add a second equality package or duplicate
custom equality boilerplate without a reason.

Choose equality based on the model's identity:

- an immutable value object may compare all meaningful fields;
- an entity-like backend model may compare a stable `id` when that is the
  intended identity;
- response wrappers should compare the fields that affect their consumers.

Equality must not omit fields that the UI or business logic relies on when
determining whether a meaningful change occurred.

---

## 5. Project Parsing Utilities

All model parsing must use the project's local helpers from:

```text
lib/core/utils/parsing_utils.dart
```

They are re-exported through:

```dart
import 'package:base/core/utils/utils.dart';
```

Use the available helpers according to the field's nullability and expected
fallback:

```dart
asStringOr
asStringOrNull
asInt
asIntOr
asIntOrNull
asDoubleOr
asDoubleOrNull
asBoolOr
asBoolOrNull
asMapOr
asMapOrNull
asListOr
asObjectListOr
asLocalDateTimeOrNull
```

Rules:

- Do not add a second parsing library when the local helpers cover the case.
- Do not duplicate the helper implementations inside Models.
- Keep tolerant wire-format handling in `parsing_utils.dart`, not scattered
  through feature Models.
- If a genuinely new wire shape is common to several models, extend the
  central parser with tests instead of adding one-off parsing in a Model.
- If a source needs provider-specific mapping, keep that mapping at the
  DataSource/model boundary and return the feature Model to the Repository.

### 5.1 Primitive Fields

Use the matching helper instead of direct casts or unchecked access:

```dart
id: asIntOr(json, 'id'),
name: asStringOr(json, 'name'),
price: asDoubleOrNull(json, 'price'),
isActive: asBoolOr(json, 'is_active'),
```

Avoid:

```dart
id: json['id'] as int,
price: double.parse(json['price']),
```

### 5.2 Nullable Fields

Use nullable helpers when the field can be absent or null:

```dart
email: asStringOrNull(json, 'email'),
couponId: asIntOrNull(json, 'coupon_id'),
createdAt: asLocalDateTimeOrNull(json, 'created_at'),
```

Do not convert a missing optional field into a misleading default unless the
model contract explicitly requires that default.

### 5.3 Nested Models

Use the map helpers before constructing a nested model:

```dart
address: asMapOrNull(json, 'address') == null
    ? null
    : AddressModel.fromJson(asMapOr(json, 'address')),
```

Do not cast nested values directly or let malformed nested data throw from a
JSON cast without a deliberate contract.

### 5.4 Collections

Use list helpers and a model mapper:

```dart
items: asObjectListOr(json, 'items', ItemModel.fromJson),
```

If the exact helper signature does not fit a source shape, normalize the
source at the DataSource boundary or add a tested central helper. Do not
spread manual `(json['items'] as List)` casts across Models.

### 5.5 Enums and Dates

Parse enum values through the project's enum extensions or a centralized enum
parser. Keep unknown-value fallbacks explicit.

Use `asLocalDateTimeOrNull` for ordinary API/cache date fields. A custom date
parser is allowed only when the source format is not supported by the central
helper and the behavior is covered by tests.

---

## 6. API, Supabase, and Cache Mapping

The same feature Model may be produced by multiple DataSources:

```text
API DataSource       → ProductModel
Supabase DataSource  → ProductModel
Cache DataSource     → ProductModel
```

Rules:

- Keep provider-specific response envelopes and field-name differences in the
  appropriate DataSource or its mapping boundary.
- Do not make a Model know whether it came from REST, Supabase, or Cache.
- Do not force local cache operations to return an API response wrapper.
- Do not duplicate one Model for each provider unless the data contracts are
  genuinely different.
- The Repository exposes a consistent feature-level contract to the Cubit.
- The Cubit must not parse raw JSON or know provider-specific field names.

For cache serialization, the Model's `toJson`/`fromJson` contract may be used
by the CacheDataSource. Cache keys and cache strategy remain DataSource and
Repository concerns, as defined by the cache rules.

---

## 7. Response Models

Response Models represent a transport response envelope, not a business
entity. They may contain parsed data, pagination, and response metadata, but
must not contain feature business decisions.

Use the `ResponseModel` suffix:

```text
ProductsResponseModel → products_response_model.dart
```

### 7.1 Shared SDK Contracts

When the installed `backend_sdk` provides a suitable contract, reuse it:

- `LoadableResponse<T>` for a loadable value;
- `PaginatedResponse<T, Self>` for paginated data;
- `ListData<T>` and `SingleData<T>` for generic wrappers;
- `PaginationModel` and `PaginationParams` for the SDK pagination contract.

Do not recreate these contracts in the application merely to rename them.
Create a local provider-neutral contract only when the SDK contract does not
fit the required behavior and the new abstraction has a real use beyond one
feature.

### 7.2 Response Responsibilities

A Response Model may:

- unwrap an API response envelope;
- expose typed `data`;
- expose pagination metadata;
- implement the required SDK response contract;
- implement `copyWithPagination` when required by the shared pagination
  extension.

A Response Model must not:

- perform repository or business logic;
- show UI feedback;
- know about Cubit states;
- decide cache-first or remote-first behavior;
- duplicate transport parsing already provided by `backend_sdk`.

### 7.3 Paginated Responses

For a paginated feature, keep the response compatible with the shared SDK
pagination engine:

```dart
class ProductsResponseModel
    implements
        PaginatedResponse<List<ProductModel>, ProductsResponseModel> {
  @override
  final List<ProductModel> data;

  @override
  final PaginationModel? pagination;

  const ProductsResponseModel({required this.data, this.pagination});
}
```

Implement the exact `copyWithPagination` signature required by the installed
SDK. Do not invent a second pagination merge contract in a feature.

---

## 8. UI Entities and ViewData

Entities represent UI-only structured data. They are not alternate names for
backend Models.

Use `*_entity.dart` or a clearly named `*_view_data.dart` file when appropriate.

Entities may:

- combine multiple Models for one screen;
- expose display-ready computed values;
- represent a card, row, section, or filter option;
- simplify widget construction.

Entities must not:

- implement `fromJson` or `toJson`;
- call API, Supabase, CacheManager, or CacheHelper;
- know backend response envelopes;
- contain Flutter widgets as reusable data contracts;
- own feature business decisions.

Data Models must remain independent of Flutter presentation types such as
`Color`, `TextStyle`, `Widget`, and `BuildContext`. Put those values in an
Entity, ViewData object, mapper, or widget configuration where appropriate.

Do not create an Entity/Mapper layer automatically for a simple feature. Add
one when it removes real presentation complexity or combines multiple source
models meaningfully.

---

## 9. Plain Classes

Plain Classes are services, helpers, managers, configurations, controllers,
parameters, or algorithms that are not data representations.

Examples:

```text
PaginationParams
ValidationHelper
LocationService
ThemeConfig
AuthManager
```

Plain Classes:

- do not require `fromJson` or `toJson`;
- do not require `Equatable` or `copyWith` unless their own contract needs it;
- may contain methods and internal state;
- must still have one focused responsibility;
- belong in the narrowest appropriate `core`, feature, or data folder.

Request parameter classes should be treated as request helpers unless they
represent data returned by or persisted to a backend.

---

## 10. Contracts and Interfaces

Interfaces and abstract classes define behavior, not data parsing.

Rules:

- Keep each independent contract in its own file.
- Do not put `fromJson`, `toJson`, or feature business logic in a base
  contract.
- Keep contracts provider-neutral when API, Supabase, and Cache can share the
  same operation.
- Keep remote and local contracts separate when their responsibilities differ.
- Reuse `backend_sdk` contracts when they already express the required
  behavior.
- Do not create an abstraction only to add a layer with no independent value.

---

## 11. State Classes Are Not Models

Feature states and `RequestState` are state-management contracts, not Data
Models, even when they live under a model directory for project organization.

Follow `cubit_states_architecture.md` for:

- `RequestState` and `ActionStateMixin`;
- `RequestStatus`;
- action and data state separation;
- state equality and event delivery;
- lifecycle and side-effect rules.

In particular:

- a State constructor must not show a toast, navigate, or perform another side
  effect;
- action feedback is handled by the scoped action listener;
- states must not depend on feature Models unless they carry a meaningful
  feature payload.

Do not duplicate the State architecture inside this Models document.

---

## 12. Forbidden Mixing

Do not mix these responsibilities:

- Model with widget or presentation logic;
- Entity with API, Supabase, or cache parsing;
- Model with Repository or DataSource calls;
- Plain Class with accidental backend serialization;
- Response Model with cache strategy or business decisions;
- Base contract with concrete feature models;
- Cubit State with toast/navigation side effects in its constructor;
- provider-specific response wrappers in local cache contracts.

---

## 13. Decision Tree

Before creating a class, answer:

1. Does it represent data received from or saved to a provider?
   - Create a `Model`.
2. Is it an API response envelope or pagination wrapper?
   - Create a `ResponseModel`, reusing SDK contracts when possible.
3. Is it only for assembling or displaying UI data?
   - Create an `Entity` or `ViewData` class.
4. Is it a helper, service, manager, configuration, or request parameter?
   - Create a focused Plain Class.
5. Does it define reusable behavior without implementation?
   - Create an interface or abstract contract.
6. Is it a request or feature transition?
   - Create a State class and follow the Cubit rules.

Only create the class after its owner, folder, file, and serialization needs
are clear.

---

## 14. Verification Checklist

Before adding or changing a class:

- [ ] Its responsibility is classified.
- [ ] Its owner is clear: Core, shared model, or feature.
- [ ] It is in the narrowest correct folder.
- [ ] It has one independent public class per file.
- [ ] A suitable `backend_sdk` contract was reused when available.
- [ ] Serialized Models use the central project parsing helpers.
- [ ] Optional fields preserve nullability correctly.
- [ ] Nested objects and collections avoid unchecked casts.
- [ ] Provider-specific mapping stays in the DataSource boundary.
- [ ] API, Supabase, and Cache use the same Model when their data represents
      the same feature concept.
- [ ] `copyWith` and value equality are added when the contract needs them,
      not by reflex.
- [ ] Models do not import or depend on Flutter presentation types.
- [ ] No state side effects or UI logic were added to a Model.
- [ ] Tests cover parsing, malformed input, nested values, collections, and
      pagination when applicable.

---

## 15. Final Philosophy

Models represent provider data. Response Models standardize transport results.
Entities represent UI data. Plain Classes provide focused behavior. Contracts
define reusable APIs. States describe feature transitions.

Keep each responsibility in its own class and file, reuse the current project
parsing and SDK contracts, and introduce additional layers only when they solve
a real architectural problem.
