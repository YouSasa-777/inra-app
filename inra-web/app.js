/* Inra web preview. All data is illustrative, taken from recent device screenshots. */

const HRV_SERIES = [
  47.2, 45.8, 48.6, 44.2, 52.1, 54.3, 41.6, 43.9, 39.8, 47.3,
  55.2, 47.9, 60.0, 50.3, 52.6, 64.8, 70.6, 55.4, 58.8, 67.2,
  56.6, 61.4, 63.1, 58.3, 64.2, 66.0, 60.8, 55.8, 55.4, 62.6
];

const MODULES = {
  recovery: {
    name: "恢复程度",
    short: "恢复",
    icon: "i-heart",
    value: "90",
    unit: "/100",
    badge: "较可信",
    context: "今天的估算",
    contextShort: "较充足",
    facts: [["HRV 水平", "94 / 100"], ["静息心率", "100 / 100"], ["昨夜睡眠", "92 / 100"], ["晨间感受", "65 / 100"]],
    series: [82, 79, 86, 83, 88, 86, 90],
    chartMin: 70,
    chartMax: 100,
    baseline: null,
    chartTitle: "恢复分趋势",
    chartMeta: "近 7 天",
    chartStart: "12/14",
    chartEnd: "12/20",
    chartAria: "近 7 天恢复分从 82 变化到 90。",
    detailNote: "恢复分由 HRV 水平、静息心率、昨夜睡眠和晨间感受加权。缺失项不会补默认值，只有可用权重足够时才给分。",
    detailSource: "Inra 恢复模型 · 较可信 · 更新于 09:52"
  },
  hrv: {
    name: "HRV",
    short: "HRV",
    icon: "i-wave",
    value: "62.6",
    unit: "ms",
    badge: "高于基线",
    context: "+22% vs 60 天基线",
    contextShort: "+22% 基线",
    facts: [["60 天基线", "51.3 ms"], ["近期 vs 基线", "+22%"], ["有效日", "7 天"], ["最近读数", "82.6 ms"]],
    series: HRV_SERIES,
    chartMin: 30,
    chartMax: 90,
    baseline: 51.3,
    chartTitle: "HRV 趋势",
    chartMeta: "近 30 天",
    chartStart: "11/21",
    chartEnd: "12/20",
    chartAria: "近 30 天 HRV 在 39.8 到 70.6 毫秒之间波动，最后为 62.6 毫秒；虚线为 60 天基线 51.3 毫秒。",
    detailNote: "HRV 不是越高越好，它需要和你自己的 60 天基线比较。这里用每日中位数，缺失的日期不补点、不连线。",
    detailSource: "Apple 健康 · 近 7 天中位数 · 更新于 09:52"
  },
  bodyBattery: {
    name: "身体电量",
    short: "电量",
    icon: "i-battery",
    value: "88",
    unit: "/100",
    badge: "实验性",
    context: "晨间 91 → 现在 88",
    contextShort: "−3 今日",
    facts: [["晨间起点", "91"], ["清醒", "1.6 小时"], ["今日步数", "92"], ["今日训练", "0 TSS"]],
    series: [52, 56, 61, 67, 73, 79, 84, 88, 91, 90.6, 90, 89.4, 88.9, 88.4, 88],
    chartMin: 0,
    chartMax: 100,
    baseline: null,
    chartTitle: "今天的走向",
    chartMeta: "现在 09:52",
    chartStart: "00:00",
    chartEnd: "现在",
    chartAria: "今天身体电量从 00:00 的低位随睡眠回升，晨间到 91，之后随清醒活动缓慢下降到现在的 88。",
    detailNote: "晨间由恢复分和昨夜睡眠估算；白天随清醒时长、今日步数和今日训练消耗。白天的休息回充尚未计入，这是实验性估算。",
    detailSource: "Apple 健康 + Inra 估算 · 实验性 · 更新于 09:52"
  },
  restingHR: {
    name: "静息心率",
    short: "心率",
    icon: "i-heart",
    value: "53",
    unit: "次/分",
    badge: "低于基线",
    context: "−5.5 vs 60 天基线",
    contextShort: "−5.5 基线",
    facts: [["60 天基线", "58.5"], ["较基线", "−5.5"], ["最近读数", "09:24"], ["有效日", "7 天"]],
    series: [59, 58, 57, 58, 56, 55, 53],
    chartMin: 45,
    chartMax: 70,
    baseline: 58.5,
    chartTitle: "静息心率",
    chartMeta: "近 7 天",
    chartStart: "12/14",
    chartEnd: "12/20",
    chartAria: "近 7 天静息心率从 59 下降到 53 次每分；虚线为 60 天基线 58.5。",
    detailNote: "静息心率相对自己的基线更有意义。这里展示最近 7 天中位数与此前 60 天基线的比较；单日读数会有波动。",
    detailSource: "Apple 健康 · 最近一次读数 09:24"
  },
  sleep: {
    name: "昨夜睡眠",
    short: "睡眠",
    icon: "i-moon",
    value: "7.4",
    unit: "小时",
    badge: "昨夜",
    context: "7 小时 21 分",
    contextShort: "7h21m",
    facts: [["昨夜睡眠", "7h 21m"], ["参考时长", "8 小时"], ["来源", "Apple Watch"]],
    series: [6.9, 7.1, 6.4, 7.8, 7.0, 7.6, 7.4],
    chartMin: 5,
    chartMax: 9,
    baseline: 8,
    chartTitle: "睡眠时长",
    chartMeta: "近 7 天",
    chartStart: "12/14",
    chartEnd: "12/20",
    chartAria: "近 7 天睡眠时长在 6.4 到 7.8 小时之间，昨夜为 7.4 小时；虚线为 8 小时参考。",
    detailNote: "睡眠时长来自 Apple Watch 的睡眠阶段记录。按 8 小时通用参考比较，不是你的个人目标；缺失的日期不补点、不连线。",
    detailSource: "Apple 健康 · 昨夜睡眠 · 更新于 09:52"
  },
  fatigue: {
    name: "疲劳",
    short: "疲劳",
    icon: "i-bolt",
    value: "27",
    unit: "/100",
    badge: "低",
    context: "实验性估算",
    contextShort: "低",
    facts: [["晨间疲劳", "3 / 5"], ["近 24h 负荷", "0 TSS"], ["HRV 基线", "+22%"], ["类型", "实验性 v0"]],
    series: [20, 26, 24, 31, 28, 25, 27],
    chartMin: 0,
    chartMax: 100,
    baseline: null,
    chartTitle: "疲劳趋势",
    chartMeta: "近 7 天",
    chartStart: "12/14",
    chartEnd: "12/20",
    chartAria: "近 7 天疲劳估算在 20 到 31 之间，当前为 27。",
    detailNote: "晨间疲劳、近 24 小时训练负荷和 HRV 相对基线下降共同构成疲劳估算。数值越高越疲劳；它是估算，不是诊断。",
    detailSource: "Inra 估算 · 实验性 · 更新于 09:52"
  },
  steps: {
    name: "今日步数",
    short: "步数",
    icon: "i-walk",
    value: "92",
    unit: "步",
    badge: "今天",
    context: "今天累计",
    contextShort: "今天",
    facts: [["今天累计", "92 步"], ["来源", "Apple 健康"], ["最近更新", "09:52"]],
    series: [64, 88, 72, 110, 84, 96, 92],
    chartMin: 0,
    chartMax: 130,
    baseline: null,
    chartTitle: "步数趋势",
    chartMeta: "近 7 天",
    chartStart: "12/14",
    chartEnd: "12/20",
    chartAria: "近 7 天步数在 64 到 110 之间，今天累计 92 步。",
    detailNote: "今天的步数来自 Apple 健康，是身体电量当前估算的消耗项之一。这里展示近 7 天步数趋势，只作日常活动参考。",
    detailSource: "Apple 健康 · 今天累计 · 更新于 09:52"
  },
  trainingLoad: {
    name: "训练负荷",
    short: "负荷",
    icon: "i-bars",
    value: "239",
    unit: "TSS",
    badge: "近 7 天",
    context: "最近 24h 0 TSS",
    contextShort: "7 天",
    facts: [["近 7 天", "239 TSS"], ["最近 24h", "0 TSS"], ["近 7 天骑行", "4 次"], ["今日", "0 TSS"]],
    series: [0, 52, 44, 0, 78, 65, 0],
    chartMin: 0,
    chartMax: 100,
    baseline: null,
    chartTitle: "每日训练负荷",
    chartMeta: "近 7 天",
    chartStart: "12/14",
    chartEnd: "12/20",
    chartAria: "近 7 天每日训练负荷为 0、52、44、0、78、65、0 TSS，合计 239。",
    detailNote: "近 7 天已同步骑行的 TSS 合计为 239；最近 24 小时与今日单独列出。TSS 是训练负荷估算，依赖 FTP 和功率数据。",
    detailSource: "iGPSPORT 已同步骑行 · 最近 7 天"
  },
  checkIn: {
    name: "晨间感受",
    short: "感受",
    icon: "i-sun",
    value: "65",
    unit: "/100",
    badge: "已记录",
    context: "精力 3 · 疲劳 2",
    contextShort: "已记录",
    facts: [["精力", "3 / 5"], ["疲劳", "2 / 5"], ["酸痛", "1 / 5"], ["压力", "2 / 5"]],
    series: [60, 62, 58, 66, 59, 63, 65],
    chartMin: 40,
    chartMax: 80,
    baseline: null,
    chartTitle: "晨间感受",
    chartMeta: "近 7 天",
    chartStart: "12/14",
    chartEnd: "12/20",
    chartAria: "近 7 天晨间感受综合分在 58 到 66 之间，今天为 65。",
    detailNote: "今日晨间感受只影响恢复估算中的晨间感受与疲劳估算中的晨间疲劳；保存打卡不会改动 Apple 健康里的任何数据。",
    detailSource: "今日晨间打卡 · 已记录"
  }
};

/* Swap icons that share names above as needed. The sprite has a walking icon fallback. */
const DEFAULT_ICON = "i-sun";

const SIZES = [
  { key: "1x1", label: "1×1", desc: "只显示数值" },
  { key: "1x2", label: "1×2", desc: "数值 + 今日变化" },
  { key: "2x2", label: "2×2", desc: "标准模块：数值 + 变化 + 小趋势" },
  { key: "2x4", label: "2×4", desc: "展开趋势、基线和证据" }
];

const DEFAULT_LAYOUT = [
  { kind: "recovery", size: "2x2" },
  { kind: "hrv", size: "2x2" },
  { kind: "bodyBattery", size: "2x4" },
  { kind: "restingHR", size: "2x2" },
  { kind: "sleep", size: "2x2" },
  { kind: "fatigue", size: "1x1" },
  { kind: "steps", size: "1x1" },
  { kind: "trainingLoad", size: "1x1" },
  { kind: "checkIn", size: "1x1" }
];

const STORAGE_KEY = "inra.web.layout.v1";
let layout = loadLayout();
let editing = false;
let selectedIndex = null;
let suppressClickUntil = 0;
let toastTimer = null;
let pressTimer = null;
let pressStart = null;

const grid = document.getElementById("moduleGrid");
const summaryView = document.getElementById("summaryView");
const detailView = document.getElementById("detailView");
const editBar = document.getElementById("editBar");
const toastEl = document.getElementById("toast");
const sheetRoot = document.getElementById("sheetRoot");

function icon(name, cls) {
  return '<svg class="' + (cls || "icon") + '" aria-hidden="true"><use href="icons.svg#' + name + '"></use></svg>';
}

function escapeHTML(value) {
  return String(value).replace(/[&<>"']/g, function (c) {
    return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c];
  });
}

function cloneDefaultLayout() {
  return DEFAULT_LAYOUT.map(function (item) { return { kind: item.kind, size: item.size }; });
}

function loadLayout() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return cloneDefaultLayout();
    const parsed = JSON.parse(raw);
    if (!Array.isArray(parsed)) return cloneDefaultLayout();
    const valid = parsed.filter(function (item) {
      return item && MODULES[item.kind] && SIZES.some(function (s) { return s.key === item.size; });
    }).map(function (item) { return { kind: item.kind, size: item.size }; });
    const seen = new Set();
    const unique = valid.filter(function (item) {
      if (seen.has(item.kind)) return false;
      seen.add(item.kind);
      return true;
    });
    if (!unique.length) return cloneDefaultLayout();
    cloneDefaultLayout().forEach(function (item) {
      if (!seen.has(item.kind)) unique.push(item);
    });
    return unique;
  } catch (error) {
    return cloneDefaultLayout();
  }
}

function saveLayout() {
  try { localStorage.setItem(STORAGE_KEY, JSON.stringify(layout)); } catch (error) { /* preview only */ }
}

function sizeParts(size) {
  const parts = size.split("x");
  return { width: Number(parts[0]), height: Number(parts[1]) };
}

function valueFont(value, base) {
  const len = String(value).length;
  if (len >= 4) return Math.round(base * 0.68);
  if (len === 3) return Math.round(base * 0.80);
  return base;
}

function chartSVG(module, options) {
  const opts = options || {};
  const width = opts.width || 300;
  const height = opts.height || 110;
  const values = module.series;
  const min = module.chartMin;
  const max = module.chartMax;
  const padX = 3;
  const padY = 5;
  const span = Math.max(max - min, 0.0001);
  const pts = values.map(function (value, index) {
    return {
      x: padX + (width - padX * 2) * index / (values.length - 1),
      y: height - padY - ((value - min) / span) * (height - padY * 2)
    };
  });
  const line = pts.map(function (point, index) {
    return (index ? "L" : "M") + point.x.toFixed(2) + " " + point.y.toFixed(2);
  }).join(" ");
  const area = line + " L" + pts[pts.length - 1].x.toFixed(2) + " " + height + " L" + pts[0].x.toFixed(2) + " " + height + " Z";
  const last = pts[pts.length - 1];
  const baseline = module.baseline == null ? "" :
    '<line class="chart-baseline" x1="' + padX + '" x2="' + (width - padX) + '" y1="' +
    (height - padY - ((module.baseline - min) / span) * (height - padY * 2)).toFixed(2) +
    '" y2="' + (height - padY - ((module.baseline - min) / span) * (height - padY * 2)).toFixed(2) + '"></line>';
  const showDots = opts.dots && values.length <= 32;
  const dots = showDots ? pts.map(function (p) {
    return '<circle class="chart-dot" cx="' + p.x.toFixed(2) + '" cy="' + p.y.toFixed(2) + '" r="' + (opts.dotRadius || 2.2) + '"></circle>';
  }).join("") :
    '<circle class="chart-dot" cx="' + last.x.toFixed(2) + '" cy="' + last.y.toFixed(2) + '" r="' + (opts.dotRadius || 2.5) + '"></circle>';

  return '<svg class="trend-chart" viewBox="0 0 ' + width + ' ' + height + '" preserveAspectRatio="none" role="img" aria-label="' +
    escapeHTML(module.chartAria) + '"><path class="chart-area" d="' + area + '"></path>' + baseline +
    '<path class="chart-line" d="' + line + '"></path>' + dots + "</svg>";
}

// A narrow vertical chart for 1×2 tiles: time runs top → bottom, value runs left → right.
function verticalChartSVG(module) {
  const width = 60;
  const height = 90;
  const padX = 6;
  const padY = 3;
  const values = module.series;
  const span = Math.max(module.chartMax - module.chartMin, 0.0001);
  const pts = values.map(function (value, index) {
    return {
      x: padX + (width - padX * 2) * (value - module.chartMin) / span,
      y: padY + (height - padY * 2) * index / (values.length - 1)
    };
  });
  const line = pts.map(function (point, index) {
    return (index ? "L" : "M") + point.x.toFixed(2) + " " + point.y.toFixed(2);
  }).join(" ");
  const area = line + " L" + padX + " " + (height - padY) + " L" + padX + " " + padY + " Z";
  const last = pts[pts.length - 1];
  const baselineX = module.baseline == null ? null : padX + (width - padX * 2) * (module.baseline - module.chartMin) / span;
  const baseline = baselineX == null ? "" :
    '<line class="chart-baseline" x1="' + baselineX.toFixed(2) + '" x2="' + baselineX.toFixed(2) + '" y1="' + padY + '" y2="' + (height - padY) + '"></line>';
  return '<svg class="trend-chart vertical-chart" viewBox="0 0 ' + width + " " + height + '" preserveAspectRatio="none" role="img" aria-label="' +
    escapeHTML(module.chartAria) + '"><path class="chart-area" d="' + area + '"></path>' + baseline +
    '<path class="chart-line" d="' + line + '"></path><circle class="chart-dot" cx="' + last.x.toFixed(2) + '" cy="' + last.y.toFixed(2) + '" r="2.2"></circle></svg>';
}

function renderModule(entry, index) {
  const module = MODULES[entry.kind];
  const size = sizeParts(entry.size);
  const accessible = module.name + "，" + module.value + " " + module.unit + "，" + module.context + "，查看详情";
  const base = 'class="module size-' + size.width + 'x' + size.height + ' kind-' + entry.kind + '" type="button" data-index="' + index + '" data-kind="' + entry.kind + '" aria-label="' + escapeHTML(accessible) + '"';
  if (size.width === 1 && size.height === 1) {
    return "<button " + base + '><span class="m11-label">' + escapeHTML(module.name) +
      '</span><span class="only-value" style="font-size:' + valueFont(module.value, 38) + 'px">' +
      escapeHTML(module.value) + "</span></button>";
  }
  if (size.width === 1 && size.height === 2) {
    return "<button " + base + ">" +
      '<span class="m12-head">' + icon(module.icon) + escapeHTML(module.short) + "</span>" +
      '<span class="m12-value" style="font-size:' + valueFont(module.value, 29) + 'px"><strong>' + escapeHTML(module.value) + "</strong><small>" + escapeHTML(module.unit) + "</small></span>" +
      '<span class="m12-trend">' + verticalChartSVG(module) + "</span>" +
      '<span class="m12-context">' + escapeHTML(module.contextShort) + "</span></button>";
  }
  if (size.width === 2 && size.height === 2) {
    return "<button " + base + ">" +
      '<span class="m-head"><span class="m-title">' + icon(module.icon) + escapeHTML(module.short) + '</span><span class="m-badge">' + escapeHTML(module.badge) + "</span></span>" +
      '<span class="m-value"><strong>' + escapeHTML(module.value) + "</strong><small>" + escapeHTML(module.unit) + "</small></span>" +
      '<span class="m-context">' + escapeHTML(module.context) + "</span>" +
      '<span class="m-mini-chart">' + chartSVG(module, { width: 300, height: 70, dotRadius: 2.2 }) + "</span></button>";
  }
  const facts = module.facts.map(function (fact) {
    return '<span class="m24-fact"><small>' + escapeHTML(fact[0]) + "</small><strong>" + escapeHTML(fact[1]) + "</strong></span>";
  }).join("");
  return "<button " + base + ">" +
    '<span class="m-head"><span class="m-title">' + icon(module.icon) + escapeHTML(module.name) + '</span><span class="m-badge">' + escapeHTML(module.badge) + "</span></span>" +
    '<span class="m-value"><strong>' + escapeHTML(module.value) + "</strong><small>" + escapeHTML(module.unit) + "</small></span>" +
    '<span class="m-context">' + escapeHTML(module.context) + "</span>" +
    '<span class="m24-chart"><span class="m24-chart-head"><strong>' + escapeHTML(module.chartTitle) + "</strong><span>" + escapeHTML(module.chartMeta) + "</span></span>" +
    chartSVG(module, { width: 300, height: 110, dotRadius: 2.3 }) +
    '<span class="m24-chart-axis"><span>' + escapeHTML(module.chartStart) + "</span><span>" + escapeHTML(module.chartEnd) + "</span></span></span>" +
    '<span class="m24-facts">' + facts + "</span></button>";
}

function renderGrid() {
  grid.innerHTML = layout.map(renderModule).join("");
}

function showSummary() {
  summaryView.hidden = false;
  detailView.hidden = true;
  detailView.innerHTML = "";
  document.querySelectorAll(".tab").forEach(function (tab) {
    tab.classList.toggle("is-active", tab.dataset.tab === "summary");
  });
}

function openDetail(kind) {
  const module = MODULES[kind];
  if (!module) return;
  detailView.innerHTML =
    '<div class="detail-top"><button type="button" class="detail-back" aria-label="返回摘要">' + icon("i-back") + "</button>" +
    '<span class="detail-title">' + escapeHTML(module.name) + '</span><span class="detail-spacer"></span></div>' +
    '<div class="detail-body"><div class="detail-eyebrow"><span>' + escapeHTML(module.detailSource) + '</span><span class="detail-badge">' + escapeHTML(module.badge) + "</span></div>" +
    '<div class="detail-score"><strong>' + escapeHTML(module.value) + "</strong><small>" + escapeHTML(module.unit) + "</small></div>" +
    '<div class="detail-context">' + escapeHTML(module.context) + "</div>" +
    '<div class="detail-facts">' + module.facts.map(function (fact) {
      return '<div class="detail-fact"><small>' + escapeHTML(fact[0]) + "</small><strong>" + escapeHTML(fact[1]) + "</strong></div>";
    }).join("") + "</div>" +
    '<figure class="detail-chart-card"><div class="detail-chart-head"><strong>' + escapeHTML(module.chartTitle) + "</strong><span>" + escapeHTML(module.chartMeta) + "</span></div>" +
    chartSVG(module, { width: 600, height: 240, dots: true, dotRadius: 3 }) +
    '<div class="chart-foot"><span>' + escapeHTML(module.chartStart) + "</span><span>" + escapeHTML(module.chartEnd) + "</span></div></figure>" +
    '<p class="detail-note">' + escapeHTML(module.detailNote) + "</p><p class=\"detail-source\">" + escapeHTML(module.detailSource) + "</p></div>";
  summaryView.hidden = true;
  detailView.hidden = false;
  detailView.scrollTop = 0;
  window.scrollTo({ top: 0, behavior: "auto" });
}

function toast(message) {
  clearTimeout(toastTimer);
  toastEl.textContent = message;
  toastEl.classList.add("show");
  toastTimer = setTimeout(function () { toastEl.classList.remove("show"); }, 2300);
}

function enterEdit() {
  if (editing) return;
  editing = true;
  document.body.classList.add("editing");
  editBar.hidden = false;
  showSummary();
  renderGrid();
}

function exitEdit() {
  editing = false;
  document.body.classList.remove("editing");
  editBar.hidden = true;
  closeSheet();
  renderGrid();
}

function closeSheet() {
  sheetRoot.innerHTML = "";
  selectedIndex = null;
}

function openSheet(index) {
  const entry = layout[index];
  if (!entry) return;
  const module = MODULES[entry.kind];
  selectedIndex = index;
  const sizeOptions = SIZES.map(function (size) {
    return '<button type="button" class="size-option" data-size="' + size.key + '" aria-pressed="' +
      (entry.size === size.key ? "true" : "false") + '"><span class="size-label">' + size.label +
      '</span><span class="size-desc">' + size.desc + "</span></button>";
  }).join("");
  sheetRoot.innerHTML =
    '<div class="sheet-overlay" data-sheet-overlay><section class="sheet" role="dialog" aria-modal="true" aria-label="调整 ' + escapeHTML(module.name) + '">' +
    '<div class="sheet-grip"></div><div class="sheet-head"><h2>' + escapeHTML(module.name) + ' · 调整模块</h2><button type="button" class="sheet-close" data-sheet-close aria-label="关闭">×</button></div>' +
    '<p class="sheet-sub">1×1 只留数值。2×4 展开走势与证据。更改立刻生效。</p>' +
    '<div class="size-options">' + sizeOptions + '</div>' +
    '<div class="sheet-move"><button type="button" data-move="-1"' + (index === 0 ? " disabled" : "") + '>↑ 前移</button><button type="button" data-move="1"' + (index === layout.length - 1 ? " disabled" : "") + '>↓ 后移</button></div>' +
    "</section></div>";
  sheetRoot.querySelectorAll("[data-size]").forEach(function (button) {
    button.addEventListener("click", function () {
      layout[selectedIndex].size = button.dataset.size;
      saveLayout();
      closeSheet();
      renderGrid();
    });
  });
  sheetRoot.querySelectorAll("[data-move]").forEach(function (button) {
    button.addEventListener("click", function () {
      const distance = Number(button.dataset.move);
      const target = selectedIndex + distance;
      if (target < 0 || target >= layout.length) return;
      const item = layout.splice(selectedIndex, 1)[0];
      layout.splice(target, 0, item);
      saveLayout();
      closeSheet();
      renderGrid();
    });
  });
  sheetRoot.querySelector("[data-sheet-close]").addEventListener("click", closeSheet);
  sheetRoot.querySelector("[data-sheet-overlay]").addEventListener("click", function (event) {
    if (event.target === event.currentTarget) closeSheet();
  });
}

function handleGridClick(event) {
  const tile = event.target.closest(".module");
  if (!tile) return;
  if (Date.now() < suppressClickUntil) return;
  const index = Number(tile.dataset.index);
  if (editing) {
    openSheet(index);
    return;
  }
  openDetail(tile.dataset.kind);
}

grid.addEventListener("click", handleGridClick);

grid.addEventListener("pointerdown", function (event) {
  if (editing || event.button !== 0 || !event.target.closest(".module")) return;
  const start = { x: event.clientX, y: event.clientY };
  pressStart = start;
  clearTimeout(pressTimer);
  pressTimer = setTimeout(function () {
    pressTimer = null;
    suppressClickUntil = Date.now() + 700;
    enterEdit();
  }, 520);
});

grid.addEventListener("pointermove", function (event) {
  if (!pressTimer || !pressStart) return;
  if (Math.hypot(event.clientX - pressStart.x, event.clientY - pressStart.y) > 8) {
    clearTimeout(pressTimer);
    pressTimer = null;
  }
});

["pointerup", "pointercancel", "pointerleave"].forEach(function (name) {
  grid.addEventListener(name, function () {
    clearTimeout(pressTimer);
    pressTimer = null;
  });
});

grid.addEventListener("contextmenu", function (event) {
  if (!editing) event.preventDefault();
});

detailView.addEventListener("click", function (event) {
  if (event.target.closest(".detail-back")) showSummary();
});

document.getElementById("doneEditing").addEventListener("click", exitEdit);
document.getElementById("resetLayout").addEventListener("click", function () {
  layout = cloneDefaultLayout();
  saveLayout();
  closeSheet();
  renderGrid();
  toast("已恢复默认布局");
});

document.querySelectorAll(".tab").forEach(function (tab) {
  tab.addEventListener("click", function () {
    if (tab.dataset.tab === "summary") {
      if (editing) exitEdit();
      showSummary();
      return;
    }
    toast("网页版这一版先只迁移了「摘要」；身体 / 运动 / 体能 / 我的仍在 iPhone Inra。");
  });
});

document.addEventListener("keydown", function (event) {
  if (event.key === "Escape") {
    if (sheetRoot.innerHTML) closeSheet();
    else if (editing) exitEdit();
    else if (!detailView.hidden) showSummary();
  }
});

/* Boot */
renderGrid();
const params = new URLSearchParams(location.search);
if (params.get("edit") === "1") {
  enterEdit();
} else if (params.get("detail") && MODULES[params.get("detail")]) {
  openDetail(params.get("detail"));
}
