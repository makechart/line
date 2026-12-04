# Change Logs

## v0.1.0

 - add `styles`: style presets for quick style picking ( `default`, `smooth`, `markers`, `bold`, `minimal` ).
   each is `{id, name: {en, zh-TW}, config}`, and `config` only has what differs from the defaults.
   styles only change the look, never structural settings such as `mode`, `stack` or `area.*`,
   since built-in charts like area, bump and streamgraph share this module
 - fix: the old boolean `dot.fill` ( `false` ) wasn't recognized ( checked `typeof` against `bool` instead of `boolean` ),
   so `fill="false"` was written and the dots turned black. `false` now uses the background color ( `transparent` by default, i.e. hollow dots ),
   and `true` uses the series color. the default ( `auto` ) is unchanged
 - fix: `area` mode drew nothing when `area.offset` was left at its default ( 0 isn't filled into the config, so the y range was NaN )
 - fix: switching `legend.position` to `bottom` gave too few y axis ticks until the next resize;
   the legend is now updated and laid out before the y axis height is measured

## v0.0.12

 - specify the `@makechart/base` version in `extend` ( `^0.2.2` ), instead of always loading the latest base ( main )


## v0.0.11

 - add `tabinfo`: descriptions ( en / zh-TW ) of the config sections, shown on the section tabs in the makechart style panel ( needs @plotdb/chart >= 3.17.0 )

## v0.0.10

 - add `desc` ( en / zh-TW ) to the config items, shown under the label in the makechart style panel

## v0.0.9

 - declare `interactions` ( needs `@plotdb/chart` >= 3.16.0 ): legend ( `value`, with `legend.crossfilter` )
   and brush ( `order` ). clicking a point does not filter
 - add `interactions:*` test cases

## v0.0.8

 - supply legend anchors ( needs `@plotdb/chart` >= 3.14.0 ), so `legend.mode: "direct"` writes each
   series name at the end of its own line instead of stacking a list to the side. the anchor is the
   last point's y, converted into the legend cell's own coordinates; the core resolves the overlaps
   and draws a leader for each label it had to move
 - add `legend:direct` test cases, including one whose series all converge on the same last value,
   so the overlap solver and the leaders are actually exercised


## v0.0.7

 - fix bug: the legend swatches and the lines took their colors from different keys, so a binding
   with a `name` set made them disagree - the legend took `binding.key` and the lines took
   `name or key`, which are two different entries in the tint, so the legend claimed the first
   palette colors and the lines got whatever came after. the legend now uses the same key, and
   shows `name` instead of the raw field key. snapshots updated: legend and lines are now one set
   of colors starting at the palette's first
 - implement the `space` scope ( needs `@plotdb/chart` >= 3.11.0 ): `space.x` takes an order index
   and `space.y` a value, so the core can draw reference lines and data-space annotations on this
   chart. the core owns no scales, so it has to ask
 - note: v0.0.6's `tint.reset` is what made this visible ( the number of colors claimed before the
   lines became the series count, so changing the series count changed a line's color ). the
   mismatch itself has always been there


## v0.0.6

 - reset tint in `parse`, so colors used by the sample data don't push real series onto interpolated
   colors ( same as pie / percent-list ). without this a 4-color palette on 4 series silently ends up
   with 4 interpolated colors instead of the declared ones


## v0.0.5

 - resize handling moves to `@plotdb/chart` ( needs >= 3.9.1 ): renders triggered by container resize
   run with `anim.immediate`, so the chart's own `@box` size check is removed. with an older
   `@plotdb/chart`, lines / dots lag behind the axes again while dragging


## v0.0.4

 - fix bug: dots didn't transition with lines ( `cx` / `cy` were set directly ); new dots are
   placed in position on enter instead of flying in from 0
 - resizing the container renders lines / dots immediately, consistent with the axes. tweening on
   every resize frame restarted the ease-in each frame, so lines lagged until dragging stopped.
   data / config changes still transition


## v0.0.3

 - extend the lite base ( `@makechart/base` `lite/index.html`, no d3 ): needs `@makechart/base` >= 0.2.0
   and `@plotdb/chart` >= 3.7.0. scales / shapes / transitions use `chart.utils`, and transitions run on
   `chart.anim`, so animation can be recorded frame by frame ( `anim.manual` / `step` )
 - fix bug: `.transition 150` didn't set the duration
 - add test cases ( `test/index.ls`, run with `npm test` via `@makechart/viewer` )


## v0.0.2

 - brush ( `cfg.brush.enabled`, off by default ): dragging horizontally emits a range filter on
   the `order` dimension. a month or value axis has far too many distinct values to enumerate,
   and next month's data would invalidate the list anyway
 - legend crossfilter ( `cfg.legend.crossfilter` ): the legend picks series, which is the
   `value` dimension — a different field from the data points' `order`, so both can be active
   at the same time. `mod.filterDims` declares both
 - support subset presentation: `shrink` and `partial`. partial is limited to plain line /
   area — stack, bump, diff and streamgraph are left alone
 - brush sync: the box is not re-aligned when it already means the same range, so the box the
   user dragged stays where it was dropped; the half-cell padding is clamped inside the view,
   so a range touching the first or last point no longer draws outside the axis; and render
   only pushes the brush when the binding actually carries a range — otherwise the render
   triggered by `setRaw` cleared the box and the `filter` right after it redrew the box
   somewhere else


## v0.0.2 (upcoming)

 - support order config with `series 1`, `series 2` and `diff` in diff mode
 - fix bug: line.cap doesn't work after initialized


## v0.0.1

init release
