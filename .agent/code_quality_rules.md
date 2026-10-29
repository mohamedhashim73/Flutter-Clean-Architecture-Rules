# Code Quality & Clean Code Rules

This document defines code-quality rules for the Base project and its
features. It applies to UI, Cubits, Repositories, DataSources, Services,
Models, Helpers, Extensions, and shared widgets.

The goal is code that is readable, predictable, testable, and easy to extend
without adding unnecessary abstractions or noise.

Architecture ownership is defined elsewhere:

- `architecture_overview.md` defines the layer and folder structure.
- `models_entities_classes_rules.md` defines Model, Entity, and class
  responsibility and placement.
- `cubit_states_architecture.md` defines Cubit and State behavior.
- `repository_and_datasource_rules.md` defines data-access boundaries.
- `rest_api_sdk_rules.md` defines REST and SDK integration.
- `cache_and_local_storage_rules.md` defines cache ownership and flow.

Do not duplicate those detailed rules here.

---

## 1. Quality Priorities

When rules conflict, prefer this order:

1. Correctness and data safety.
2. Clear architectural boundaries.
3. Readability and maintainability.
4. Testability and lifecycle safety.
5. Minimal code and consistent style.

Clean code is not code with the fewest characters. A meaningful name, local
variable, comment, or abstraction is allowed when it makes behavior clearer.

---

## 2. Formatting and Analyzer Baseline

Before delivering a change:

- Run `dart format` on changed Dart files.
- Run `flutter analyze` on the affected scope.
- Run the relevant tests.
- Run `git diff --check`.
- Do not introduce new analyzer errors or warnings.

Existing informational lints may be handled separately when they are outside
the requested scope. Do not hide new problems merely to make the analyzer
quiet.

Use the repository's `analysis_options.yaml` as the active lint configuration.
Do not add broad lint suppressions to avoid fixing a local issue.

---

## 3. Default Values

Do not pass an argument when omitting it produces the same behavior and the
explicit value adds no meaning.

Prefer:

```dart
ProductsPage(
  cubit: cubit,
)
```

instead of repeating defaults such as `isLoading: false` or `refresh: false`.

Passing a default value is allowed when:

- the value is required by a public contract;
- it documents an intentional decision in context;
- it makes a nullable or mode-dependent behavior unambiguous;
- it is dynamic or calculated;
- it improves readability more than omission would.

Do not turn this rule into a mechanical ban on explicit `false`, `null`, zero,
or empty values. Intent and behavior take priority over reducing characters.

---

## 4. File Ownership and Class Size

Every independent public class should have one clear owner and its own file.

Rules:

- Keep one independent public class per file.
- Keep each interface and concrete implementation in separate files.
- Keep one responsibility per class.
- Extract a class when it has an independent lifecycle, contract, or reusable
  responsibility—not merely because a file is long.
- A tightly coupled private implementation may remain beside its owner when it
  is not reusable elsewhere.
- A `StatefulWidget` and its private `State` may remain in the same file.
- Utility files may contain related top-level functions or extensions when the
  file has one focused utility responsibility.
- Apply the rule strictly to new code and touched code; migrate legacy files
  gradually instead of performing unrelated mass restructuring.

Detailed placement of Models, Entities, and contracts belongs to the
specialized architecture rule files listed above.

---

## 5. Naming Rules

Names must reveal intent and remain consistent with the project conventions.

### 5.1 File Names

Use `snake_case.dart`.

Use responsibility suffixes:

```text
*_page.dart
*_widget.dart
*_cubit.dart
*_states.dart   // only where the active State organization requires it
*_model.dart
*_response_model.dart
*_entity.dart
*_repository.dart
*_data_source.dart
*_service.dart
*_extensions.dart
```

The owning architecture rule decides whether a class is a Model, Entity,
DataSource, or another type. Do not choose a suffix merely from the folder.

### 5.2 Class Names

- Use PascalCase.
- Use the matching responsibility suffix where it improves discoverability:
  `ProductsCubit`, `ProductModel`, `ProductsRepository`,
  `ProductCardWidget`.
- Avoid vague names such as `Helper2`, `ManagerNew`, `CommonClass`, or
  `DataObject`.
- Avoid duplicated suffixes such as `ProductModelData` or
  `ProductWidgetComponent`.

### 5.3 Methods and Variables

- Use lowerCamelCase.
- Use action-oriented method names: `loadProducts`, `saveProfile`,
  `clearCache`.
- Avoid names that describe implementation noise, such as
  `getProductsFromApiAndUpdateUi`.
- Avoid unexplained abbreviations.
- Boolean names should begin with `is`, `has`, `can`, `should`, or `was` when
  appropriate.

Prefer:

```dart
final selectedProduct = ...;
final isLoading = ...;
```

Avoid:

```dart
final prd = ...;
final selectedProductObjectData = ...;
```

### 5.4 References to Cubits

Use a single clear reference:

```dart
final cubit = sl<ProductsCubit>();
```

or:

```dart
final _cubit = sl<ProductsCubit>();
```

Do not create aliases for the same Cubit or object merely to use a longer
name in another scope.

---

## 6. Widget Composition Rules

Pages and widgets should compose the UI; business logic remains in the Cubit,
Repository, or appropriate service.

- Prefer `StatelessWidget` when no local mutable UI state is required.
- Use `StatefulWidget` only for genuine local state or lifecycle ownership.
- Do not create a function that returns a complete reusable widget section.

Avoid:

```dart
Widget buildHeader(BuildContext context) {
  return ...;
}
```

Prefer a dedicated file and class:

```dart
class HeaderWidget extends StatelessWidget {
  const HeaderWidget({super.key});

  @override
  Widget build(BuildContext context) => ...;
}
```

Small callbacks remain valid and are not considered Widget functions:

```dart
itemBuilder: (index) => ProductRowWidget(product: products[index]),
```

Do not put API calls, cache access, navigation decisions, or business rules in
widget builders. Use `BlocBuilder` for rendering and listeners for UI effects.

---

## 7. Local Variables and Aliases

Do not create local variables only to rename a value used once. A local
variable is encouraged when it:

- is reused;
- avoids repeating an expensive or side-effectful operation;
- names a meaningful concept;
- simplifies a complex expression;
- makes branching or layout easier to read.

Do not duplicate the same mutable source of truth under multiple names.

Avoid:

```dart
final products = cubit.products;
```

when it is used once and adds no meaning.

Allow:

```dart
final visibleProducts = cubit.products
    .where((product) => product.isVisible)
    .toList();
```

when the name describes a meaningful derived concept or the value is reused.

Do not hide business decisions inside a local variable merely to make a build
method look shorter. Move meaningful business logic to its owner.

---

## 8. Constructors and Immutability

- Prefer `const` constructors whenever all fields allow it.
- Keep fields `final` unless mutation is an explicit part of the class
  contract.
- Order constructor parameters consistently:
  1. required data;
  2. optional configuration;
  3. callbacks.
- Avoid constructors with unrelated configuration groups.
- Do not add parameters that simply expose internal implementation details.
- Use named parameters for public constructors with multiple optional or
  semantically different values.

Models, Entities, and immutable state payloads should not expose mutable
collections without a clear ownership contract.

---

## 9. Imports and Dependency Direction

- Remove unused imports.
- Prefer the project's established barrel exports when they do not create
  cycles or hide important ownership.
- Do not import a feature into Core.
- Do not make UI depend directly on API clients, Supabase clients, cache
  storage, or feature DataSources.
- Do not make Cubits depend on provider implementations.
- Do not add a package when an existing project or SDK capability is suitable.
- Avoid circular imports and unnecessary `part` relationships.
- Keep provider-specific dependencies at the DataSource or infrastructure
  boundary.

Use `dynamic` only when the external contract is genuinely dynamic. Convert
external data to typed values at the parsing or DataSource boundary.

---

## 10. Extensions, Helpers, and Services

Use an extension only when the operation is:

- small;
- pure;
- reusable;
- naturally attached to the receiver.

Extensions must not perform API calls, cache access, dependency resolution,
navigation, state mutation, asynchronous orchestration, or Cubit emissions.

Use a helper or service when the operation has no natural receiver or requires
multiple unrelated inputs. Keep the class focused and do not create wrappers
that only forward one method without adding a contract or policy.

---

## 11. Errors, Logging, and Async Safety

- Use the centralized error handler and logging service.
- Do not use raw `print` for application diagnostics.
- Do not expose stack traces, tokens, or sensitive payloads to users.
- Do not swallow an exception without a deliberate fallback or log policy.
- Check lifecycle ownership before completing asynchronous UI work.
- Do not emit to a closed Cubit.
- Keep retry, cache fallback, and request policy in their designated layer.
- Do not show Toasts or navigate from a Model, State constructor, or widget
  `build` method.

Follow the specialized Cubit, API, Repository, and Cache rules for the exact
ownership of each operation.

---

## 12. Comments and Documentation

Write a comment only when code alone cannot communicate an important reason,
constraint, invariant, workaround, lifecycle rule, or public usage contract.

- Use `///` for durable public API documentation.
- Use `//` for a local implementation reason.
- Do not restate an obvious name or method signature.
- Do not use decorative banners or ASCII separators instead of structure.
- A `TODO` must describe the remaining work or reference a tracking item.
- Keep lint suppressions narrow and explain non-obvious suppressions.
- Update comments when the implementation changes.

---

## 13. Dead Code and Cleanup

Do not leave:

- unused imports;
- unreachable files;
- obsolete wrappers;
- fully commented-out implementations;
- duplicate classes or aliases;
- unused parameters and fields.

Before deleting code, check imports, exports, routes, dependency injection,
generated bindings, configuration, and tests. Use `@Deprecated` only for a
public API that needs a documented migration period; do not use it to retain
private dead code.

Do not perform unrelated cleanup during a feature change. Keep cleanup scoped,
verified, and easy to review.

---

## 14. Avoid Overengineering

- Do not add a Repository, DataSource, Mapper, UseCase, Manager, or wrapper
  without a real responsibility or replacement boundary.
- Do not create pagination, caching, or state machinery for a feature that
  does not need it.
- Do not split a class solely to satisfy an arbitrary line count.
- Do not combine unrelated responsibilities merely to reduce file count.
- Prefer existing Base helpers and SDK contracts after verifying their
  signatures.
- Preserve current behavior unless the requested change explicitly changes
  it.

---

## 15. Verification Checklist

Before delivering code:

- [ ] The class and file have one clear responsibility.
- [ ] Naming follows the relevant suffix and layer rules.
- [ ] New independent public classes are in separate files.
- [ ] No unnecessary Widget-returning helper methods were added.
- [ ] Default arguments are omitted unless intentional.
- [ ] Imports and dependencies are clean.
- [ ] No provider boundary was bypassed.
- [ ] No UI side effect was added to a builder, Model, or State constructor.
- [ ] Async completions respect lifecycle and Cubit closure.
- [ ] Comments explain decisions rather than restating code.
- [ ] Dead code and commented-out implementations were not introduced.
- [ ] Changed files are formatted.
- [ ] Analyzer and relevant tests pass.
- [ ] `git diff --check` passes.

---

## 16. Final Philosophy

Good code makes responsibility obvious. Keep classes focused, files
predictable, dependencies directional, and abstractions justified. Use the
specialized architecture rules for placement and behavior, and keep this file
focused on the quality of the code itself.
