# Core Widgets Architecture Rules

This document defines how shared widgets in `lib/core/widgets/` are selected,
used, extended, and kept independent from feature business logic.

Core widgets provide reusable presentation behavior. They do not own feature
data, API calls, cache policy, Cubit business logic, or navigation decisions.

Related rules:

- `ui_architecture_rules.md` — page composition, layout, and responsiveness.
- `shimmer_ui_rules.md` — detailed shimmer and skeleton design.
- `cubit_states_architecture.md` — state, builder, and listener behavior.
- `cache_and_local_storage_rules.md` — cache ownership and data flow.

---

## 1. Current Core Widget Location

Shared widgets currently live under:

```text
lib/core/widgets/
```

The shared export file is:

```text
lib/core/widgets/widgets.dart
```

It may use `part` directives for the existing library organization, but every
independent public class should still have one clear source-file owner. New
code must not add unrelated classes to an existing implementation file merely
because that file is already exported through a `part` directive.

---

## 2. Available Core Widgets

Use the actual shared widgets that exist in the Base project:

| Area | Available widgets / entry points |
|---|---|
| Lists and grids | `CustomListviewWidget`, `PaginatedListviewWidget`, `CustomHorizontalSingleChildScrollWidget`, `PaginatedHorizontalListviewWidget`, `PaginatedHorizontalSingleChildScrollWidget`, `CustomAlignedGridWidget`, `ShimmerListViewWidget` |
| Buttons | `BtnWidget`, `CustomBtnWidget`, `TextBtnWidget`, `IconBtnWidget` |
| Inputs | `TxtFieldWidget`, `SearchTextFieldWidget`, `PinCodeTxtFieldWidget`, `DropDownBtnWidget<T>` |
| Images | `CustomImage` |
| Dialogs | `showAdaptiveDialogWidget`, `AskColumnWidget`, `DialogContentWidget` |
| Feedback | `AppToast.showToast` |
| Data rendering | `DataStateBuilderWidget`, `LoadingViewWidget`, `EmptyViewWidget`, `ErrorViewWidget` |
| Shimmer | `ShimmerItemWidget`, `ShimmerListViewWidget` |
| Small composition helpers | `WidgetSwitcher`, `ConditionalPadding`, `ConditionalFlexWidget`, `ConditionalRefreshIndicator`, `StackWidget`, `SwitchTileWidget`, `CustomExpansionListTileWidget` |
| Action feedback | `ActionStateListenerWidget<B, S>` |

Do not document or require a Core widget that does not exist. A new shared
widget may be added only after confirming that its behavior is reusable across
features.

---

## 3. Shared Widget Adoption

Before creating a feature widget, check whether a Core widget already provides
the required behavior.

Use the Core widget when it matches the feature's need. Do not recreate the
same loading, button, image, input, dialog, list, or feedback behavior in a
Feature.

Do not create a Feature wrapper that only renames a Core widget or forwards the
same parameters. A Feature wrapper is valid when it:

- composes a Core widget into a meaningful Feature layout;
- adds Feature-specific semantics or presentation behavior;
- maps Feature data into a Core widget contract;
- owns a layout that is not reusable globally.

Do not force a Core widget when its API does not fit the required behavior. A
Flutter primitive is allowed when no existing Core widget provides the needed
semantics, accessibility, layout, or interaction.

---

## 4. Core Widget Responsibilities

Core widgets may own:

- shared visual styling and theme defaults;
- reusable layout behavior;
- loading and disabled presentation;
- common input behavior and validation presentation;
- shared image loading and fallback presentation;
- common dialog, toast, and empty/error/loading presentation;
- reusable scrolling and list mechanics.

Core widgets must not own:

- API, Supabase, or cache access;
- Repository or DataSource calls;
- feature business decisions;
- Cubit creation or disposal;
- feature navigation policy;
- mutation of feature data;
- provider-specific error parsing.

Callbacks supplied by a Feature may notify its owner of a user interaction.
The Core widget must not decide what that callback means.

---

## 5. Lists, Grids, and Scrolling

### 5.1 Selection

Choose the shared list or grid according to rendering behavior:

- normal repeated vertical content → `CustomListviewWidget`;
- vertical load-more rendering → `PaginatedListviewWidget`;
- horizontal repeated content → `CustomHorizontalSingleChildScrollWidget`;
- horizontal load-more rendering → the applicable paginated horizontal widget;
- grid content → `CustomAlignedGridWidget`;
- shimmer-only repeated placeholders → `ShimmerListViewWidget`.

The Cubit or Repository owns pagination decisions and data loading. The list
widget only renders the supplied items and exposes the needed scroll callbacks
or controller behavior.

### 5.2 Scroll Ownership

- A screen should have one clear vertical scroll owner.
- Avoid nested vertical scrollables unless constraints and ownership are
  intentional.
- Use `SingleChildScrollView` for short bounded content such as a form when it
  is clearer than a list widget.
- Use `CustomScrollView` when the page genuinely needs slivers or mixed
  scrolling sections.
- Do not put API calls, pagination triggers, or cache writes inside item
  builders.

### 5.3 Manual Rendering

Do not recreate a shared behavior manually when a matching Core widget exists.
However, these are valid when the content is static or the Core API does not
fit:

- a small static `Column` or `Row`;
- a custom sliver composition;
- a one-off layout with different semantics;
- a primitive list used for a specialized interaction not supported by the
  shared widget.

The rule prevents duplicated behavior; it does not ban Flutter primitives.

---

## 6. Buttons and Interactive Controls

### 6.1 Buttons

Use:

- `BtnWidget` for standard app buttons and loading/disabled states;
- `CustomBtnWidget` when the entire button child is custom;
- `TextBtnWidget` for text-only actions;
- `IconBtnWidget` for icon-only actions.

Core button widgets should centralize visual defaults, loading presentation,
disabled presentation, spacing, and tap forwarding.

Feature code supplies the title, icon, child, and callback. Business logic
stays in the Cubit or owning layer.

Do not use `GestureDetector` as a replacement for a button when a Core button
already provides the required semantics. `GestureDetector` remains valid for a
non-button gesture or a deliberate custom interaction.

### 6.2 Dropdowns and Fields

Use `DropDownBtnWidget<T>` for a standard shared dropdown and the appropriate
text-field widget for shared input behavior.

Rules:

- Controllers and form business state belong to the owning Cubit or form
  owner, not inside a reusable Core field.
- A Core field may own short-lived visual focus or formatting behavior that it
  creates itself, and must dispose resources it owns.
- Validation presentation may be supplied by the Feature; validation policy
  belongs to the appropriate business/form owner.
- Do not add Feature-specific API or cache behavior to an input widget.

---

## 7. Images, Dialogs, and Feedback

### 7.1 Images

Use `CustomImage` when the shared asset/network/SVG behavior fits the need.
It centralizes common sizing, fit, radius, shimmer background, and image
fallback behavior.

Do not make `CustomImage` decide Feature-specific placeholders, permissions,
or remote data policy. A Feature-specific image composition may wrap it.

### 7.2 Dialogs

Use `showAdaptiveDialogWidget` and the shared dialog content widgets for common
confirmation and adaptive dialog behavior.

Feature code supplies content and callbacks. Dialog helpers must not perform
API calls or own Feature business logic.

Create a custom dialog when the interaction or layout is genuinely different;
do not duplicate the adaptive dialog implementation for a small style change.

### 7.3 Toasts

Use `AppToast.showToast` from the shared feedback path.

Action feedback is triggered by `ActionStateListenerWidget`, which calls the
existing `RequestState.handleActionState` contract for terminal action states.

Rules:

- Do not show a toast from a State constructor.
- Do not show a toast from a widget `build` method.
- Do not duplicate overlay or Snackbar implementations in Features.
- `onTap` belongs to the visible feedback interaction; it is not an automatic
  success callback.

---

## 8. DataStateBuilderWidget

`DataStateBuilderWidget` is an optional rendering helper for data screens. It
currently receives a resolved `DataState`, not a raw Cubit State.

Use it when a screen benefits from shared loading, success, empty, error,
refresh, and shimmer rendering. Do not force it onto a screen that has no data
loading or needs a different layout.

It may render:

- `LoadingViewWidget` or a supplied shimmer;
- the success child;
- `EmptyViewWidget` when successful data is empty;
- `ErrorViewWidget` with an optional retry callback;
- existing content during refresh when the resolved DataState preserves it.

The widget must not:

- fetch data;
- decide cache-first or remote-first behavior;
- call a Repository or DataSource;
- show action toasts;
- treat an unrelated action state as a page data request.

### 8.1 Action State Separation

Action states must not replace the page's data UI.

Use one scoped `ActionStateListenerWidget` for terminal action feedback and
filter action states from page-level builders:

```dart
buildWhen: (_, current) => current is! ActionStateMixin
```

An action button may use a separate narrow `BlocBuilder` or selector to render
its own loading state.

Do not call `handleActionState()` from a State constructor. Do not pass action
feedback messages into page-level error rendering.

---

## 9. Loading, Empty, Error, and Shimmer

Use the existing shared widgets when their presentation fits:

- `LoadingViewWidget` for shared progress presentation;
- `EmptyViewWidget` for the standard empty state;
- `ErrorViewWidget` for standard failure and retry presentation;
- `ShimmerItemWidget` as the base placeholder shell;
- `ShimmerListViewWidget` for repeated shimmer rendering.

Detailed skeleton composition and visual matching belong in
`shimmer_ui_rules.md`.

Rules:

- Loading widgets render loading; they do not initiate requests.
- Empty widgets represent a successful empty result, not a loading or failure
  state.
- Error widgets receive a retry callback from the owning layer; they do not
  create or own the Cubit.
- Feature shimmer widgets may compose `ShimmerItemWidget` to match the real
  card's size and structure.
- Do not replace valid existing content with a full-screen shimmer during a
  refresh unless the feature explicitly has no previous data.

---

## 10. Theme, Accessibility, and Responsive Behavior

Core widgets should use shared theme values and remain usable across the
supported text directions, screen sizes, and themes.

Before changing a shared default, check:

- all current consumers;
- loading, disabled, empty, and error states;
- light and dark theme behavior when supported;
- RTL and LTR layout;
- text scaling and overflow;
- tap target and semantic behavior;
- responsive and landscape layouts.

Do not change a shared widget solely to match one Feature mock. Use a Feature
composition or a clearly named reusable variant when the behavior is local.

---

## 11. Adding or Evolving a Core Widget

Add a Core widget only when at least one of these is true:

- the behavior is already repeated across Features;
- the behavior is a clear application-wide design-system primitive;
- centralizing it prevents inconsistent accessibility or lifecycle behavior;
- the replacement boundary is intentional and documented.

Before changing or adding one:

1. Search all existing consumers.
2. Confirm the correct location under `lib/core/widgets/`.
3. Keep the API focused and avoid feature names in the shared widget.
4. Preserve existing defaults unless a deliberate migration is planned.
5. Add or update widget tests for important behavior.
6. Format, analyze, test, and inspect the affected UI when practical.

Do not expand a Core widget for one Feature's special case. Do not create a
Core abstraction that only forwards an existing Flutter widget without adding
shared value.

---

## 12. Forbidden Patterns

- API, Supabase, cache, or Repository calls inside Core widgets.
- Cubit creation inside a reusable Core widget.
- Navigation policy hidden in a generic widget.
- Toasts from `build`, Models, or State constructors.
- Duplicate list, pagination, image, input, dialog, or shimmer behavior when
  an applicable Core widget exists.
- Feature-specific business naming inside a shared Core widget.
- Forcing every screen to use `DataStateBuilderWidget`.
- Treating action loading/failure as page data loading/error.
- Changing shared defaults to satisfy one Feature without reviewing consumers.
- Documenting or depending on Core widgets that do not exist.

---

## 13. Verification Checklist

Before delivering a Core widget change:

- [ ] The widget has one clear reusable responsibility.
- [ ] The path and export match the actual `lib/core/widgets/` structure.
- [ ] No Feature, API, cache, Repository, or Cubit dependency was introduced.
- [ ] Existing Core widgets were checked before adding a duplicate.
- [ ] The API does not expose unnecessary defaults or internal details.
- [ ] Owned controllers, focus nodes, subscriptions, and overlays have a clear
      lifecycle owner.
- [ ] Data, action, loading, empty, and error states remain separated.
- [ ] Theme, RTL, accessibility, and responsive behavior were considered.
- [ ] New independent public classes have clear source-file ownership.
- [ ] Relevant widget tests were added or updated.
- [ ] Changed Dart files are formatted and analyzer-clean for new issues.
- [ ] `git diff --check` passes.

---

## 14. Final Philosophy

Core widgets centralize repeated presentation behavior without becoming a
second business layer. Reuse them when they fit, extend them only for broadly
reusable capabilities, and keep Feature-specific data and decisions outside
the shared UI infrastructure.
