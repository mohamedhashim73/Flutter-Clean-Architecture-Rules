# Shimmer and Skeleton UI Rules

Shimmer is a visual placeholder for content that is loading. It must resemble
the real UI closely enough that the layout does not jump when data arrives.

These rules apply to the Base project and to Feature-specific shimmer widgets
in Kenzi, Watib, and future applications built on the Base.

Detailed shared-widget ownership belongs to `core_widgets_rules.md`. Data
loading and action-state ownership belongs to `cubit_states_architecture.md`.

---

## 1. Core Shimmer Components

The current Base components are:

```text
lib/core/widgets/shimmer_widgets/shimmer_item_widget.dart
    → ShimmerItemWidget

lib/core/widgets/custom_listview_widgets/custom_listview_widget.dart
    → ShimmerListViewWidget
```

`ShimmerItemWidget` is the atomic placeholder block. Use it for text bars,
image blocks, icon circles, badges, and other small skeleton pieces.

`ShimmerListViewWidget` repeats a complete shimmer item or card in a scrollable
list. It does not decide whether the request should run or whether the data is
empty.

Use the existing project shimmer color and dimension/theme values. Do not add a
new arbitrary gray or a second shimmer system inside a Feature.

---

## 2. The Real Widget Is the Source of Truth

Every Feature-specific shimmer must be designed as a loading twin of the real
widget it replaces.

Before creating a shimmer:

1. Read the real card, row, section, or page widget.
2. Keep the same outer container, width, height, radius, border, padding, and
   spacing.
3. Replace content with placeholder blocks only; do not redesign the layout.
4. Compare loading and loaded states at the same screen size.

The shimmer should preserve:

- the same card shell and background behavior;
- the same image aspect ratio and crop area;
- the same number and order of content rows;
- the same alignment and gaps;
- the same icon, badge, chip, and trailing-control positions;
- the same list or grid spacing and page padding.

The goal is visual stability, not a generic gray rectangle.

---

## 3. One Shimmer Class per Reusable UI Unit

Create a dedicated `StatelessWidget` for each reusable real UI unit that needs
loading support:

```text
product_card_widget.dart
product_card_shimmer_widget.dart

news_card_widget.dart
news_card_shimmer_widget.dart
```

For a complete page or section, a dedicated shimmer widget is also allowed
when the page contains several coordinated sections:

```text
home_page_shimmer_widget.dart
news_list_shimmer_widget.dart
```

Keep the shimmer beside the real Feature widget. Do not put every Feature
shimmer into `core/`; only the atomic and repeated generic components belong
there.

Each independent shimmer class should have its own file. A small private
helper may remain inside the shimmer file when it is tightly coupled to that
shimmer and is not reusable elsewhere.

---

## 4. Text Placeholder Geometry

Text placeholders must look like text, not like full-width content panels.

Rules:

- Match the real text's approximate line height.
- Match the number of lines that the real widget normally displays.
- Use finite widths for text bars whenever the layout is known.
- Make the title and summary widths different.
- Make the last line shorter when the real text can wrap.
- Keep the same start/end alignment as the real text, including RTL layouts.
- Do not let every text bar use `double.infinity`.

For a fixed card width, use deliberate widths that approximate the real text
hierarchy:

```dart
ShimmerItemWidget(width: 64, height: 12),
ShimmerItemWidget(width: 196, height: 18),
ShimmerItemWidget(width: 140, height: 14),
ShimmerItemWidget(width: 72, height: 14),
```

For an expanded responsive area, derive a bounded width from the available
space rather than filling it blindly:

```dart
LayoutBuilder(
  builder: (context, constraints) {
    final width = constraints.maxWidth.isFinite
        ? constraints.maxWidth * 0.65
        : 120;
    return ShimmerItemWidget(width: width, height: 14);
  },
)
```

Use wider bars for primary titles, medium bars for summaries, and shorter bars
for metadata, dates, labels, and trailing actions. The exact percentage is a
visual decision based on the real widget; do not use one ratio for every row.

---

## 5. Images, Icons, Badges, and Chips

### Images

An image placeholder must preserve the real image's:

- width and height;
- aspect ratio;
- border radius or clipped edge;
- position in a `Stack`, row, or card;
- loading background behavior.

Do not replace a large real image with a small generic bar. Do not stretch a
square placeholder into a banner or use a full-width block when the real image
has a fixed card width.

### Icons

Represent an icon with a placeholder that has the same square size and a
rounded or circular shape appropriate to the real icon container.

When an icon has a label, keep them together as a small row with the same gap:

```dart
Row(
  children: [
    ShimmerItemWidget(width: 16, height: 16, radius: 8),
    SizedBox(width: 4),
    ShimmerItemWidget(width: 40, height: 12),
  ],
)
```

Do not use a large rectangle to represent a small icon or remove a trailing
icon that affects the real row's width.

### Badges and Chips

Match the real badge/chip's approximate width, height, padding, and pill radius.
If the badge text is dynamic, use a bounded width rather than stretching it to
the entire row.

---

## 6. Outer Card and Section Shells

The outer shell should normally remain the same as the real widget:

- card color or surface color;
- border;
- radius;
- clipping;
- padding;
- elevation or shadow when visually important.

Only inner content should become shimmer blocks unless the real container itself
is a plain image or fully loading surface.

This prevents a visible transition from one card shape to another and avoids
vertical layout jumps.

For a real card with a fixed image and a text area, preserve the exact total
card height. For a row with an expanded text area, use `Expanded`, bounded
constraints, or the same fixed height as the real row so placeholder content
cannot collapse or overflow.

---

## 7. Lists, Grids, and Page Shimmers

### Initial Loading

When there is no usable data, render a repeated list/grid of complete shimmer
cards using `ShimmerListViewWidget` or the appropriate shared list widget.

Use the same:

- page padding;
- separator spacing;
- grid cross-axis count;
- card width and height;
- scroll direction;
- section order.

Do not put a tall list of shimmer cards inside a `Column` when the real content
belongs in a scrollable list; this causes overflow and changes scroll behavior.

### Paginated Loading

The current `PaginatedListviewWidget` and its horizontal variants support two
different visual cases:

1. Full initial shimmer when `shimmerListIsEnabled` is enabled and there is no
   usable content.
2. A trailing shimmer item while existing items remain visible and another page
   is loading.

The Cubit/Repository decides whether another page is needed. The list widget
only receives the current length, total/count, shimmer widget, and loading
flags.

When the final page is reached, disable the trailing shimmer so no empty
placeholder row remains.

### Legacy Non-paginated Lists

`CustomListviewWidget` supports the legacy `shimmerShownCondition` and
`shimmerCount` behavior. Use it for bounded non-paginated lists where that API
matches the feature. Prefer the paginated widget for real load-more flows.

### Padding and Spacing

The real list and its shimmer must use the same padding and separators. Do not
wrap the shimmer in a second container with different insets.

If `DataStateBuilderWidget` is used, pass or compose the same padding explicitly
for the success content and the shimmer list; do not assume an unused padding
parameter is forwarded automatically.

---

## 8. DataState and Refresh Behavior

Shimmer is a data-rendering concern, not an action-feedback concern.

Rules:

- Use shimmer for initial data loading when no valid content exists.
- Keep valid existing content visible during refresh when the feature contract
  supports it.
- Do not replace a populated page with a full-screen shimmer because an
  unrelated action is loading or failing.
- Do not show shimmer for a successful empty response; use `EmptyViewWidget`.
- Do not show shimmer for a terminal data failure; use `ErrorViewWidget`.
- Action states are handled by `ActionStateListenerWidget` and a narrow action
  builder, not by the page's shimmer resolver.

Page-level builders must exclude action states when they derive the
`DataState` used by `DataStateBuilderWidget`:

```dart
buildWhen: (_, current) => current is! ActionStateMixin
```

---

## 9. Shimmer Color and Animation

Use the existing `AppColors.kShimmer` and shared theme/dimension values. Do not
introduce arbitrary gray values per Feature.

Rules:

- Keep shimmer contrast subtle enough that text bars remain placeholders, not
  dark content.
- Use a shared shimmer color variant only when the design system provides one.
- If a color transparency adjustment is needed, follow the current Flutter API
  and avoid deprecated color methods.
- Do not add a separate animation package or shimmer implementation inside a
  Feature when the Base already provides the required behavior.
- Keep borders off for inner placeholder bars when the real content has no
  border; preserve the outer card border when the real card has one.

The current `ShimmerItemWidget` is an atomic visual block. If the project later
adds a shared animated shimmer effect, keep the animation implementation
centralized rather than rebuilding it in each card.

---

## 10. Responsive and RTL Requirements

Shimmer geometry must adapt with the same rules as the real widget:

- use the same responsive dimensions or breakpoints;
- preserve the same RTL/LTR start and end positions;
- keep icon and label order consistent with the loaded widget;
- avoid hardcoded widths that overflow on narrow screens;
- use bounded responsive widths for text placeholders;
- verify landscape and tablet layouts when the real widget supports them.

Do not use a full-width text bar simply because it is easier on one screen
size. A skeleton that overflows or changes the card's alignment is incorrect.

---

## 11. Forbidden Patterns

- A generic full-screen gray rectangle for a structured card.
- Text bars that all use the full available width.
- Different card height, padding, radius, or spacing between shimmer and loaded
  states.
- Removing real icons, badges, chips, or trailing controls from the skeleton
  when they affect layout.
- Building a page list of shimmer cards inside a non-scrollable `Column` when
  the real page is scrollable.
- Showing shimmer for an empty success or terminal error state.
- Showing page shimmer for an unrelated Action State.
- Duplicating the atomic shimmer or list shimmer implementation in a Feature.
- Using arbitrary colors or deprecated color APIs without a design-system
  reason.
- Hiding real data during refresh when the feature can keep it visible.

---

## 12. Verification Checklist

Before delivering a shimmer implementation:

- [ ] The real widget was inspected first.
- [ ] A dedicated shimmer class exists for each reusable card or section.
- [ ] The outer shell, dimensions, radius, padding, and spacing match the real
      widget.
- [ ] Text bars have realistic finite widths and line heights.
- [ ] The last or secondary text bars are intentionally shorter where
      appropriate.
- [ ] Images preserve their real aspect ratio and position.
- [ ] Icons, badges, and chips preserve their geometry and gaps.
- [ ] The same list/grid padding and separators are used.
- [ ] Initial loading and trailing pagination loading are distinguished.
- [ ] Existing valid data remains visible during refresh when appropriate.
- [ ] Empty and error states do not render shimmer.
- [ ] Action states are excluded from page-level data rendering.
- [ ] RTL, narrow, tablet, and landscape layouts were considered.
- [ ] Shared colors and atomic shimmer widgets are reused.
- [ ] Relevant widget tests or visual checks were added when practical.

---

## 13. Final Philosophy

A shimmer is a geometric loading twin of the real UI. Its success is measured
by how naturally it transitions into the loaded widget: same structure, same
space, same hierarchy, and only the content temporarily replaced by subtle
placeholder blocks.
