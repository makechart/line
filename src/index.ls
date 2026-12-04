module.exports =
  pkg:
    name: 'line', version: '0.0.1'
    # lite: 不帶 d3 的 base. 補間改用 chart.anim, 可以逐格錄影 ( 見 @plotdb/chart utils/anim )
    extend: {name: "@makechart/base", version: "^0.2.2", path: "lite/index.html"}
    dependencies: []
    i18n:
      "zh-TW":
        "y axis": "Y軸"
        "x axis": "X軸"
        "rank": "順位"

  init: ({root, context, pubsub, t}) ->
    pubsub.fire \init, mod: mod {context, t}

mod = ({context, t}) ->
  {chart} = context
  {scale: Scale, shape, brush: Brush, debounce, anim: {join}} = chart.utils
  svgns = "http://www.w3.org/2000/svg"
  append-g = (p) -> p.appendChild document.createElementNS(svgns, \g)
  sample-count = 4
  sample: ->
    raw: [0 to 20].map (val) ~>
      ret = {}
      [1 to sample-count].map (i) ->
        ret["val#i"] = 100 + +(i * Math.random! * (10 - Math.abs(10 - val)) + val).toFixed(2) >? 0.1
        ret["val#i"] = (ret["val#i"]).toFixed(2)
      ret.order = val
      ret
    binding:
      value: [1 to sample-count].map -> {key: "val#it"}
      order: {key: \order}
  # 樣式預設集: 編輯器套用時先重設為預設值, 再深度合併 config ( palette 與 background 保留 ),
  # 所以 config 只寫跟預設不同的部分
  styles:
    * id: \default, name: {en: "Default", "zh-TW": "預設"}, config: {}
    # 平滑曲線, 不畫點, 加淡格線
    * id: \smooth, name: {en: "Smooth", "zh-TW": "平滑曲線"}
      config:
        line: {mode: \curve, stroke-width: 2}
        dot: {show: false}
        yaxis: {grid: {show: true}}
    # 粗一點的線配白底空心大圓點
    * id: \markers, name: {en: "Markers", "zh-TW": "資料點"}
      config:
        line: {stroke-width: 2}
        dot: {size: 4.5, stroke-width: 2, fill: \#fff}
        yaxis: {grid: {show: true, dash: '3 3'}}
    # 線下填色
    * id: \area, name: {en: "Area", "zh-TW": "面積填色"}
      config:
        mode: \area
        area: {opacity: 0.15}
        line: {stroke-width: 2}
        dot: {show: false}
    # 粗線, 名字直接標在線尾, 不用圖例
    * id: \bold, name: {en: "Bold, labeled", "zh-TW": "粗線直標"}
      config:
        line: {stroke-width: 4}
        dot: {show: false}
        legend: {mode: \direct}
    # 極簡: 細線, 不畫點, 拿掉 Y 軸線改用虛線格線, 圖例放到下方
    * id: \minimal, name: {en: "Minimal", "zh-TW": "極簡"}
      config:
        line: {stroke-width: 1.5}
        dot: {show: false}
        yaxis: {baseline: {show: false}, grid: {show: true, dash: '2 4', opacity: 0.25}}
        legend: {position: \bottom}
  config: chart.utils.config.from({
    preset: \default
    legend: \legend
    label: \label
    xaxis: \axis
    tip: \tip
  }) <<<
    yaxis: chart.utils.config.from({preset: \axis}) <<<
      cutoff: type: \number, default: 0, min: 0, max: 100, step: 0.5, desc: {en: "where the y axis starts when all values are positive, as a percent of the smallest value; 0 starts at zero, 100 starts at the smallest value ( line and diff modes only )", "zh-TW": "數值都是正的時候 Y 軸從哪裡開始，以最小值的百分比表示；0 從零開始，100 從最小值開始 ( 只用於 line 與 diff 模式 )"}
    mode: type: \choice, values: <[line area streamgraph bump diff]>, default: \line, desc: {en: "chart type: line draws lines, area fills under them, streamgraph stacks areas around the center, bump plots each series' rank, diff colors the gap between the first two series", "zh-TW": "圖表類型：line 折線，area 填滿線下的面積，streamgraph 以中線為準堆疊面積，bump 畫出各系列的排名，diff 以顏色標出前兩個系列的差距"}
    stack: type: \boolean, desc: {en: "stack the series on top of each other instead of drawing them from zero ( line and area modes )", "zh-TW": "把各系列往上疊加，而不是都從零畫起 ( 用於 line 與 area 模式 )"}
    brush:
      enabled: type: \boolean, default: false, desc: {en: "drag across the chart to select a range on the x axis, to filter other charts on a dashboard", "zh-TW": "在圖上拖拉選取 X 軸的一段範圍，用來篩選儀表板上的其他圖"}
    area:
      opacity: type: \number, default: 0.5, min: 0.01, max: 1, step: 0.01, desc: {en: "fill opacity of the areas ( 0 to 1 )", "zh-TW": "面積填色的不透明度 ( 0 到 1 )"}
      offset: type: \number, default: 0, min: 0, max: 1, step: 0.01, desc: {en: "shift each unstacked area upward by a step so they overlap like a ridgeline, as a fraction of the chart height ( 0 to 1, area mode only )", "zh-TW": "未堆疊時把每個面積逐一往上錯開，像山脊圖一樣重疊，以圖高的比例表示 ( 0 到 1，只用於 area 模式 )"}
      percent: type: \boolean, default: false, desc: {en: "scale the stacked areas so every point adds up to 100% ( area mode with stack on )", "zh-TW": "把堆疊的面積換算成每個點加總為 100% ( 用於 area 模式並開啟堆疊時 )"}
    line:
      mode: type: \choice, values: <[curve linear]>, default: \linear, desc: {en: "how points are joined: linear uses straight segments, curve uses a smooth curve", "zh-TW": "點與點怎麼連：linear 用直線，curve 用平滑曲線"}
      stroke-width: type: \number, default: 1, min: 0, max: 100, step: 0.5, desc: {en: "thickness of the lines ( px )", "zh-TW": "線條粗細 ( px )"}
      cap: type: \choice, values: <[butt round square]>, default: \round, desc: {en: "shape of the line ends: butt cuts flat at the end, round and square extend past it", "zh-TW": "線段端點的形狀：butt 齊頭截斷，round 與 square 會凸出端點"}
      join: type: \choice, values: <[bevel miter round]>, default: \round, desc: {en: "shape of the corners where line segments meet", "zh-TW": "線段轉折處的形狀"}
    diff:
      positive: type: \color, default: \#09f, desc: {en: "color of the gap where series 2 is above series 1", "zh-TW": "第二個系列高於第一個系列時，差距的顏色"}
      negative: type: \color, default: \#f90, desc: {en: "color of the gap where series 2 is below series 1", "zh-TW": "第二個系列低於第一個系列時，差距的顏色"}
      order: type: \choice, default: \none, values: ['none', 'series 1', 'series 2', 'diff'], desc: {en: "sort the x axis by series 1, series 2 or their difference; none keeps the data order ( diff mode only )", "zh-TW": "X 軸依第一系列、第二系列或兩者差值排序；none 照資料原本的順序 ( 只用於 diff 模式 )"}
    dot:
      show: type: \boolean, default: true, desc: {en: "draw a dot at each data point", "zh-TW": "在每個資料點畫一個圓點"}
      stroke-width: type: \number, default: 1, min: 0, max: 100, step: 0.5, desc: {en: "thickness of the dot outlines ( px )", "zh-TW": "圓點外框粗細 ( px )"}
      fill:
        type: \color, default: \auto, presets: <[auto]>
        desc: {en: "fill color of the dots; auto uses the series color", "zh-TW": "圓點的填色；auto 使用該系列的顏色"}
        i18n: en: {"auto": "Auto"}, "zh-TW": {"auto": "自動"}
      size: type: \number, default: 3, min: 1, max: 100, step: 0.5, desc: {en: "radius of the dots ( px )", "zh-TW": "圓點半徑 ( px )"}
  # 段落 ( tab ) 的說明, key 是段落的路徑. preset 的段落由 chart.utils.config.tabinfo 掛上來, 共用的 common 由核心補
  tabinfo: chart.utils.config.tabinfo({xaxis: \axis, yaxis: \axis, legend: \legend, label: \label, tip: \tip}) <<<
    brush: desc: {en: "drag across the chart to select a range on the x axis, which filters other charts on a dashboard", "zh-TW": "在圖上拖拉選取 X 軸的一段範圍，並篩選儀表板上的其他圖"}
    area: desc: {en: "fill of the areas under the lines, in area mode", "zh-TW": "線下面積的填色，用於 area 模式"}
    line: desc: {en: "how the lines are drawn: curve, thickness and the shape of ends and corners", "zh-TW": "線條的畫法：曲線、粗細，以及端點與轉折的形狀"}
    diff: desc: {en: "colors and order of the gap between the first two series, in diff mode", "zh-TW": "前兩個系列之間差距的顏色與排序，用於 diff 模式"}
    dot: desc: {en: "the dots drawn at each data point", "zh-TW": "畫在每個資料點上的圓點"}
  dimension:
    value: {type: \R, name: "y axis", multiple: true}
    order: {type: \ON, name: "x axis"}
  init: ->
    <[yaxis xaxis view legend]>.map ~> @{}g[it] = @layout.get-group(it)
    <[diff line dot]>.map ~> @g[it] = append-g @g.view
    # brush 疊在最上層. x 軸是連續的, 所以發出去的是 range 而不是值列表 -
    # 月份 / 數值這種欄位相異值太多, 列舉不完也撐不過新資料進來
    @g.brush = append-g @g.view
    @brush = new Brush dir: \x
    @range = "null"
    brush-end = debounce 150, (e) ~>
      if !@cfg.brush.enabled => return
      sel = e.selection
      if (r = JSON.stringify(sel)) == @range => return else @range = r
      if !sel => return @filter {order: undefined}, true
      [lo, hi] = sel.map ~> @scale.x.invert it
      inside = @data.filter -> it._order >= lo and it._order <= hi
      if !inside.length => return @filter {order: undefined}, true
      @filter {order: {type: \range, value: [inside.0.order, inside[* - 1].order]}}, true
    @brush.on \end, brush-end
    @brush.on \brush, brush-end
    @tint = tint = new chart.utils.tint!
    @line = shape.line!
      .defined ~>
        !isNaN(it.y1)
      .x ~> @scale.x it.x
      .y ~> @scale.y it.y1
    @area = shape.area!
      .defined ~>
        !isNaN(it.y1) and !isNaN(it.y0)
      .x ~> @scale.x it.x
      .y0 ~> @scale.y it.y0
      .y1 ~> @scale.y it.y1
    # partial 用的第二條線 - 走 y1s ( 子集的值 ), 其餘與上面同一套
    @line-sub = shape.line!
      .defined ~> !isNaN(it.y1s)
      .x ~> @scale.x it.x
      .y ~> @scale.y it.y1s
    @area-sub = shape.area!
      .defined ~> !isNaN(it.y1s) and !isNaN(it.y0)
      .x ~> @scale.x it.x
      .y0 ~> @scale.y it.y0
      .y1 ~> @scale.y it.y1s
    @xaxis = new chart.utils.axis layout: @layout, name: \xaxis, direction: \bottom
    @yaxis = new chart.utils.axis layout: @layout, name: \yaxis, direction: \left
    @tip = new chart.utils.tip {
      root: @root,
      range: ~> return @layout.get-node \view .getBoundingClientRect!
    }
    @_evthdr = {}
    @root.addEventListener \mouseout, @_evthdr.out = (evt) ~> @tip.hide!now!
    @root.addEventListener \mousemove, @_evthdr.move = (evt) ~>
      x = evt.clientX - @layout.get-node(\view).getBoundingClientRect!x
      y = evt.clientY - @layout.get-node(\view).getBoundingClientRect!y
      if @cfg.mode == \streamgraph =>
        series = evt.target.__data__
        if !(series and series.pts) => return
        bind = series.bind
        min = {d: -1, p: null}
        for j from 0 til series.pts.length =>
          p = series.pts[j]
          if isNaN(p.y1) or isNaN(p.x) => continue
          dx = Math.abs(@scale.x(p.x) - x)
          if min.d < 0 or min.d > dx => min <<< {d: dx, p}
        pt = min.p
      else
        min = {d: -1, p: null, series: null}
        for i from 0 til @parsed.length =>
          series = @parsed[i]
          for j from 0 til series.pts.length =>
            p = series.pts[j]
            if isNaN(p.y1) or isNaN(p.x) => continue
            dx = Math.abs(@scale.x(p.x) - x)
            dy = Math.abs(@scale.y(p.y1) - y)
            d = (dx ** 2) + (dy ** 2)
            if min.d < 0 or min.d > d => min <<< {d, p, series}
        if !(min.p and min.d and min.series) => return
        bind = min.series.bind
        pt = min.p

      data = {
        name: """#{if bind => bind.name or bind.key or ''} /
        #{pt.data.orderText or pt.data.order or pt.x}#{(@binding.order or {}).unit or ''}
        """
        value: if isNaN(pt.v) => '-' else "#{@fmt pt.v}#{if bind => (bind.unit or '') else ''}"
      }
      box = x: @scale.x(pt.x), y: @scale.y(pt.y)
      @tip.render {data, evt: evt, box}

    @legend = new chart.utils.legend do
      layout: @layout
      root: @root
      name: \legend
      shape: (d) -> @setAttribute \fill, tint.get d.text
      direction: \vertical
      cfg: selectable: true
    # direct labeling 的錨點: 每條線末端的高度.
    # legend 畫在自己的格子裡, 所以換算成 legend 格子的座標
    @legend.anchor (d) ~>
      ss = (@parsed or []).filter -> (it.bind or {}).key == d.key
      if !ss.length => return null
      pts = ss.0.pts or []
      if !pts.length => return null
      v = pts[pts.length - 1].y1
      if !(v?) or isNaN(v) => return null
      [vb, lb] = [(@layout.get-box \view), (@layout.get-box \legend)]
      (vb.y + @scale.y(v)) - lb.y

    @legend.on \select, ~>
      # legend.crossfilter 打開時, 勾選就是對外的 filter ( 見 local.legend-to-filter )
      if (@cfg.legend or {}).crossfilter => return @local.legend-to-filter!
      @bind!; @resize!; @render!
    @scale = { x: Scale.linear!, y: Scale.linear! }

  # line 的 legend 項目是 binding.value 的 key. 用 data.series 展開出來的話,
  # 那些 key 就是資料值 ( 書系名 ), 拿來 crossfilter 講得通; 手挑欄位當 measure 的
  # 就不該打開 - 所以由 cfg 決定, 不由圖表類型決定.
  #
  # 資料座標 -> 繪圖區座標. 核心的參考線與資料座標註記靠這個問路 -
  # scale 是每張圖自己建的, 核心沒有. x 吃的是 order ( 資料點的序號 ), y 吃的是數值
  space:
    x: (v) -> if @scale and @scale.x => @scale.x(v) else null
    y: (v) -> if @scale and @scale.y => @scale.y(v) else null

  # 注意這一維是 value, 跟資料點所在的 order 維是不同欄位 - host 兩邊分開對應.
  # value = legend 挑的 series; order = brush 拉的區間. 兩維各自對應不同欄位
  filter-dims: ->
    ret = []
    if (@cfg.legend or {}).crossfilter => ret.push \value
    if (@cfg.brush or {}).enabled => ret.push \order
    ret

  # 點資料點不發 filter
  interactions: ->
    ret = {}
    if (@cfg.legend or {}).crossfilter => ret.legend = <[value]>
    if (@cfg.brush or {}).enabled => ret.brush = <[order]>
    ret

  filter: (filters, internal) ->
    if (@cfg.legend or {}).crossfilter =>
      vs = (((@binding.value or [])[0] or {}).filter or {}).value
      # [] 是「一項都沒選」, 跟「沒有篩選」( undefined ) 不一樣
      @legend.select (if vs? => vs else null)
    # internal = brush 自己發的, 不必回頭再動 brush
    if internal or !(@cfg.brush or {}).enabled => return
    @local.sync-brush!


  destroy: ->
    @root.removeEventListener \mouseout, @_evthdr.out
    @root.removeEventListener \mousemove, @_evthdr.move
    @tip.destroy!

  parse: ->
    # 配色是依「第幾個遇到的 key」分配的, 不重置的話範例資料用掉的色號會留著,
    # 真實資料只好拿內插出來的顏色 - pie 與 percent-list 本來就有這一行
    @tint.reset!
    @data.map (d,i) ->
      d.order-text = '' + (if !(d.order?) => i else d.order)
      d._order = if !(d.order?) or isNaN(+d.order) => i else +d.order
    if @cfg.diff.order and @cfg.diff.order != \none and @cfg.mode == \diff =>
      order = @cfg.diff.order
      @data.map (d) ~>
        d._order = if order == 'series 1' => d.value.0
        else if order == 'series 2' => d.value.1
        else d.value.1 - d.value.0
    @data.sort (a,b) -> if a._order > b._order => 1 else if a._order == b._order => 0 else -1
    if @cfg.diff.order and @cfg.mode == \diff =>
      @data.map (d,i) -> d._order = i


  bind: ->
    @legend.config({} <<< @cfg.legend <<< (if @cfg.mode == \diff => {selectable: false} else {}))
    bind-value = @binding.value or []
    @legend.data(
      (
        if @cfg.mode == \diff => [bind-value.0, bind-value.1].filter(-> it)
        else @binding.value or []
      # text 同時是「顯示的文字」與「取色的 key」( legend 的 shape 用 tint.get d.text ),
      # 而線是用 name or key 取色 - 兩邊不一致的話, binding 有設 name 時 legend 會先佔掉
      # palette 前幾色, 線只好拿後面的, 圓點跟線就對不起來.
      # 改成跟線同一個 key, 順便讓 legend 顯示的是 name 而不是欄位代號
      ).map -> {key: it.key, text: (it.name or it.key)}
    )
    # is-visible: shrink 時等於 is-selected ( 沒勾的整條不畫 ), dim 時全部都畫,
    # 由下面的 opacity 決定深淺
    binds = bind-value.map((b,i) -> {b, i}).filter (d,i) ~> @legend.is-visible d.b.key

    # if bump
    if @cfg.mode == \bump =>
      @parsed = []
      dd = @data.map (d) ~>
        ret = {} <<< d
        v = ret.value.map (d,i) ~> {i: i, v: if @legend.is-visible(@binding.value[i].key) => d else NaN}
        v.sort (a,b) ->
          if isNaN(a.v) and isNaN(b.v) => return 0
          else if isNaN(b.v) => return -1
          else if isNaN(a.v) => return 1
          return b.v - a.v
        v.map (d,i) -> d.r = i + 1
        v.sort (a,b) -> a.i - b.i
        ret.value = v.map ->
          # there is a rank even if v is NaN ...
          it.r
          # or alternatively, dont show rank for a NaN value.
          #if isNaN(it.v) => NaN else it.r
        ret.original-value = v.map -> it.v
        ret

    dd = dd or @data

    if @cfg.mode == \streamgraph =>
      sums = dd.map (d) ->
        sum = 0
        for i from 0 til d.value.length => sum += d.value[i]
        sum
      [smin, smax] = [Math.min.apply(Math, sums), Math.max.apply(Math, sums)]
    else
      [sums, smin, smax] = [dd.map(-> 0), 0, 0]
    @parsed = []
    line0 = dd.map -> 0
    # 100% stacked area chart
    if @cfg.mode == \area and @cfg.stack and @cfg.area.percent =>
      sum = dd.map (d) -> binds.reduce(((a,b) -> a + d.value[b.i]),0) or 1
    else
      sum = dd.map -> 1
    # partial 只在單純的折線 / 面積上成立 - 堆疊、bump、diff 各自有自己的 y 累積方式,
    # 子集要怎麼疊回去沒有單一答案, 那些模式先退回 dim
    partial = @subset.mode! == \partial and !!@_subset and !@cfg.stack and !(@cfg.mode in <[bump diff streamgraph]>)
    @partial = partial
    for i from 0 til binds.length =>
      [p,b] = [(if i > 0 => binds[i - 1] else null), binds[i]]
      line1 = dd.map (d,j) -> line0[j] + (d.value[b.i]/sum[j])
      line1s = if !partial => null
      else dd.map (d,j) ->
        v = if d.subset => +((d.subset.value or [])[b.i]) else 0
        line0[j] + ((if isNaN(v) => 0 else v) / sum[j])
      @parsed.push {
        pts: (dd or @data).map (d,j) ->
          data: d
          y0: line0[j] - (sums[j] / 2) + (smax - smin) / 2
          y1: line1[j] - (sums[j] / 2) + (smax - smin) / 2
          y1s: if line1s => line1s[j] - (sums[j] / 2) + (smax - smin) / 2 else NaN
          x: d._order
          v: if d.original-value => d.original-value[b.i] else d.value[b.i]
        bind: b.b
        color: b.b.name or b.b.key
      }
      if (@cfg.stack and !(@cfg.mode in <[bump diff]>)) or (@cfg.mode in <[streamgraph]>) => line0 = line1

    # for difference chart
    @bars = []
    if @cfg.mode == \diff =>
      for i from 0 til dd.length =>
        d = dd[i]
        [yl, yh] = if !(d.value?) => [undefined, undefined]
        else if d.value.1 > d.value.0 => [d.value.0, d.value.1]
        else [d.value.1, d.value.0]
        if isNaN(yl) or isNaN(yh) => continue
        @bars.push {y0: d.value.0, y1: d.value.1, yl, yh, x: d._order}
      @parsed = if !@parsed.1 => [] else [@parsed.0, @parsed.1]

  resize: ->
    @fmt = chart.utils.format.from @cfg.label.format
    @root.querySelector('.pdl-layout').classList.toggle \legend-bottom, @cfg.legend.position == \bottom
    # ensure dot rendered inside canvas
    view-node = @root.querySelector('.pdl-layout div[data-type=layout]')
    view-node.style.padding = "#{Math.max(@cfg.dot.size + @cfg.dot.strokeWidth/2, @cfg.line.strokeWidth/2)}px"
    @line.curve if @cfg.line.mode == \curve => shape.curve.catmull-rom else shape.curve.linear
    @area.curve if @cfg.line.mode == \curve => shape.curve.catmull-rom else shape.curve.linear
    @tip.toggle(if @cfg.{}tip.enabled? => @cfg.tip.enabled else true)
    [miny,maxy] = [NaN,NaN]
    for i from 0 til @parsed.length =>
      for j from 0 til @parsed[i].pts.length =>
        p = @parsed[i].pts[j]
        if !(@cfg.mode in <[line diff]>) =>
          if !isNaN(p.y0) and (miny > p.y0 or isNaN(miny)) => miny = p.y0
        if !isNaN(p.y1) and (miny > p.y1 or isNaN(miny)) => miny = p.y1
        if !isNaN(p.y0) and (maxy < p.y0 or isNaN(maxy)) => maxy = p.y0
        if !isNaN(p.y1) and (maxy < p.y1 or isNaN(maxy)) => maxy = p.y1
    if isNaN(miny) => miny = 0
    if isNaN(maxy) => maxy = 0
    if @cfg.mode in <[line diff]> =>
      if miny > 0 => miny = miny * (@cfg.yaxis.cutoff or 0) / 100
      if maxy < 0 => maxy = maxy * (@cfg.yaxis.cutoff or 0) / 100
    @extent =
      x: do ~>
        vs = @data.map(-> it._order).filter -> it? and !isNaN(it)
        if vs.length => [Math.min.apply(Math, vs), Math.max.apply(Math, vs)] else [undefined, undefined]
      y: [
        if @cfg.mode == \bump => miny >? 1 else miny,
        if @cfg.mode == \bump => @parsed.length or 1
        else if maxy == miny => miny + 1
        else maxy
      ]

    @scale.x.domain @extent.x
    @scale.y.domain (if @cfg.mode == \bump => [@extent.y.1, @extent.y.0] else @extent.y)

    @legend.config({} <<< @cfg.legend <<< (if @cfg.mode == \diff => {selectable: false} else {}))
    @legend.update!
    # 圖例要先更新並重排版面, 下面量到的 yaxis 高度才對 - 不然圖例從右邊換到下方時,
    # 量到的是還沒排成橫的圖例擠出來的高度, 刻度會太少 ( 要再 resize 一次才對 )
    @layout.update false
    max-tick = Math.ceil(@layout.get-box \yaxis .height / 40) >? 2
    yticks = if @cfg.mode == \bump => [1 to ((@parsed.length or 1) >? 1)]
    else @scale.y.ticks((@cfg.{}yaxis.tick.count or 4) <? max-tick)
    yfmt = chart.utils.format.auto yticks

    @yaxis.config @cfg.yaxis
    @yaxis.ticks yticks
    @yaxis.scale @scale.y
    if @cfg.mode == \bump =>
      @yaxis.caption t \rank
    else
      if @parsed.length > 1 =>
        units = Array.from(new Set(@parsed.map -> it.bind.unit)).filter -> it
        if units.length > 1 => @yaxis.caption('')
        else @yaxis.caption( units.0 or '')
      else
        v = (@parsed.0 or {}).bind or {}
        @yaxis.caption( (v.name or v.key or '') + if v.unit => "(#{v.unit})" else '')

    @xaxis.config @cfg.xaxis
    @xaxis.ticks @data.map -> {v: it._order, t: it.order-text}
    @xaxis.scale @scale.x
    @xaxis.caption(
      if @binding.order =>
        ((that.name or that.key or '') + (if @binding.order.unit => "(#{@binding.order.unit})" else ''))
      else ''
    )

    # xaxis and yaxis affect each other and they all affect view.
    # we may need to update them until stable but for now we simply layout twice.
    for i from 0 til 2 =>
      @layout.update false
      box = @layout.get-box('view')
      [w,h] = [box.width, box.height]
      @tint.set @cfg.palette
      r = @cfg.dot.size + @cfg.dot.strokeWidth
      # area.offset 的預設值是 0, 核心不會把 falsy 的預設值填進 cfg, 所以要自己補 0 ( 不然 y 的範圍是 NaN, 面積畫不出來 )
      offset = if !@cfg.stack and @cfg.mode == \area => (@cfg.area.offset or 0) else 0
      @scale.x.range [0, w - r]
      @scale.y.range [h, h * offset]
      @brush.extent [[0, 0], [(w >? 1), (h >? 1)]]
      @xaxis.render!
      @yaxis.render!

  render: ->
    {scale,tint,extent,cfg} = @
    r = @cfg.dot.size
    vbox = @layout.get-box \view
    lbox = @layout.get-box \yaxis
    yseg = @parsed.length >? 1
    yoffset = if !@cfg.stack and @cfg.mode == \area => (@box.height - @cfg.dot.size) * (@cfg.area.offset or 0) else 0

    # 容器縮放時 @plotdb/chart ( >= 3.9.1 ) 會開 anim.immediate, 這裡照常補間即可
    tween = (n, attrs) ~> @anim.tween n, attrs, {duration: 150}
    drop = (n) ~>
      @anim.interrupt n
      n.remove!
    set = (n, attrs) -> for k, v of attrs => n.setAttribute k, v

    dj = join root: @g.diff, tag: \line, cls: \data, data: @bars
    dj.exit.map drop
    dj.enter.map (n) ->
      d = n.__data__
      ym = scale.y(d.yh) + Math.abs(scale.y(d.yh) - scale.y(d.yl)) / 2
      set n, {x1: scale.x(d.x), x2: scale.x(d.x), y1: ym, y2: ym, opacity: 0}
    dj.nodes.map (n) ->
      d = n.__data__
      n.setAttribute \stroke-linecap, cfg.line.cap
      tween n, do
        x1: scale.x d.x
        x2: scale.x d.x
        y1: scale.y d.yh
        y2: scale.y(d.yh) + Math.abs(scale.y(d.yh) - scale.y(d.yl))
        stroke: if (d.y1 > d.y0) > 0 => cfg.diff.positive else cfg.diff.negative
        "stroke-width": cfg.line.stroke-width
        opacity: 1

    p = [@parsed[i] for i from @parsed.length - 1 to 0 by -1]
    area-mode = @cfg.mode in <[streamgraph area]>
    opacity-of = (d) ~> if @legend.is-selected(d.bind.key) => 1 else @legend.opacity!
    # 沒有位移 ( 包含 yoffset 算不出來的 NaN ) 就不寫 transform, 跟 d3 的 transform 補間結果一樣
    shift = (i) ->
      v = (yseg - i - 1) * yoffset / yseg
      if !v => '' else "translate(0,-#v)"
    lj = join root: @g.line, tag: \path, cls: \data, data: (if @cfg.mode == \diff => [] else p), key: (-> it.bind.key)
    lj.exit.map drop
    lj.enter.map (n) ~>
      d = n.__data__
      set n, do
        fill: \none
        d: if area-mode => @area d.pts else @line d.pts
        stroke: @tint.get d.color
        "stroke-width": cfg.line.stroke-width
    lj.nodes.map (n, i) ~>
      d = n.__data__
      c = @tint.get d.color
      tween n, do
        transform: shift i
        "style:opacity": opacity-of d
        d: if area-mode => @area d.pts else @line d.pts
        # partial 時整條線先灰化當底 ( 未篩選的全體 ), 真正的顏色畫在下面那一層
        stroke: if @partial => @subset.color(c) else c
        "stroke-width": cfg.line.stroke-width
        fill: if area-mode => @tint.get(d.color) else \none
        "fill-opacity": cfg.area.opacity
        "stroke-linecap": cfg.line.cap
        "stroke-linejoin": cfg.line.join

    # partial 的那一層: 同一條線在子集上的位置. 灰底 + 彩線 = 「總量多少、選中多少」
    sj = join root: @g.line, tag: \path, cls: \subset, data: (if @partial => p else []), key: (-> it.bind.key)
    sj.exit.map drop
    sj.enter.map (n) ->
      n.setAttribute \fill, \none
      n.style.pointerEvents = \none
    sj.nodes.map (n, i) ~>
      d = n.__data__
      tween n, do
        transform: shift i
        "style:opacity": opacity-of d
        d: if area-mode => @area-sub d.pts else @line-sub d.pts
        stroke: @tint.get d.color
        "stroke-width": cfg.line.stroke-width
        fill: if area-mode => @tint.get(d.color) else \none
        "fill-opacity": cfg.area.opacity
        "stroke-linecap": cfg.line.cap
        "stroke-linejoin": cfg.line.join

    self = @
    dot-data = if !@cfg.dot.show => [] else @parsed
    gj = join root: @g.dot, tag: \g, cls: \dot, data: dot-data, key: (-> it.bind.key)
    gj.exit.map drop
    gj.nodes.map (g, j) ~>
      d = g.__data__
      g.style.opacity = opacity-of d
      # old dot.fill is of type `boolean` which controls if we should fill or not
      # new config provides color with customized `auto` value,
      # indicating use the value of corresponding line automatically.
      fill = if typeof(cfg.dot.fill) == \bool or !(cfg.dot.fill?) or cfg.dot.fill == \auto =>
        if cfg.dot.fill => tint.get(d.color) else cfg.background
      else cfg.dot.fill
      # NaN 的點收到底線上淡出; 其他點 partial 時跟著彩線走 - 灰線是背景參照, 真正的值在子集那條
      pos = (pt) ->
        if isNaN pt.y1 =>
          cx: if isNaN(scale.x pt.x) => scale.x(extent.x.0) else scale.x(pt.x)
          cy: scale.y(extent.y.0)
        else
          cx: scale.x pt.x
          cy: scale.y(if self.partial and !isNaN(pt.y1s) => pt.y1s else pt.y1) - j * yoffset / yseg
      cj = join root: g, tag: \circle, cls: \dot, data: d.pts
      cj.exit.map drop
      # 新的點直接放到定位, 不然 cx / cy 會從 0 補間飛進來
      cj.enter.map (n) ->
        set n, {r: r, fill: fill, stroke: tint.get(d.bind.name or d.bind.key), "stroke-width": cfg.dot.stroke-width} <<< pos(n.__data__)
      cj.nodes.map (n) ->
        pt = n.__data__
        {cx, cy} = pos pt
        if isNaN pt.y1 => tween n, {cx, cy, opacity: 0}
        else
          set n, do
            r: r
            fill: fill
            stroke: tint.get d.color
            "stroke-width": cfg.dot.stroke-width
          tween n, {cx, cy, opacity: 1}

    if @cfg.brush.enabled =>
      @g.brush.style.display = \block
      @brush.attach @g.brush
      # 灌回來的區間要在 brush 掛好之後才推得動. 但只在確實有區間時才推 -
      # binding 每次 render 都重建, 不判斷的話 set-raw 觸發的這個 render 會先把框清掉
      # ( 此時 binding 上還沒有 filter ), 接著 host 灌回選取時就重畫一個對齊格線的框,
      # 看起來就是使用者拉的框自己跳走了. 清框由 mod.filter 那條路負責
      if ((@binding.order or {}).filter) => @local.sync-brush!
    else @g.brush.style.display = \none
    @g.brush.querySelectorAll \rect.selection .forEach -> it.setAttribute \shape-rendering, \auto

    @legend.render!
    @xaxis.render!
    @yaxis.render!

  # 這張圖自己的工具方法. `local` 是核心保留給圖表的位置, 核心不管裡面有什麼,
  # 建構時會綁到實例上, 所以呼叫端寫 `@local.xxx()` 就好
  local:

    # 外面灌進來的區間 -> brush 的像素位置
    sync-brush: ->
      if !@brush or !@brush.attached! => return
      f = (@binding.order or {}).filter
      vs = (f or {}).value
      if !(f and vs and vs.length == 2) =>
        @range = "null"
        return @brush.move null
      inside = @data.filter -> it.order >= vs.0 and it.order <= vs.1
      if !inside.length =>
        @range = "null"
        return @brush.move null
      # 目前這個框已經框到同一段就不要動它. host 每次 render 都會把選取灌回來,
      # 不擋的話使用者放開滑鼠就會看到框跳去對齊格線 - 選的東西沒變, 只是框自己動了
      if (cur = @brush.selection!) =>
        [lo, hi] = cur.map ~> @scale.x.invert it
        ins = @data.filter -> it._order >= lo and it._order <= hi
        if ins.length and ins.0.order == vs.0 and ins[* - 1].order == vs.1 => return
      # 兩端各外推半格, 讓端點的資料點明確落在框內. 但不能推出視圖 -
      # 頭尾兩個資料點就在軸的兩端, 外推會讓框突出去蓋到軸外
      box = @layout.get-box \view
      pad = (@scale.x(1) - @scale.x(0)) / 2
      sel = [
        (@scale.x(inside.0._order) - pad) >? 0
        (@scale.x(inside[* - 1]._order) + pad) <? box.width
      ]
      @range = JSON.stringify sel
      @brush.move sel

    legend-to-filter: ->
      vs = @legend.selected!
      @filter {value: (if vs? => {type: \index, value: vs} else undefined)}, true
