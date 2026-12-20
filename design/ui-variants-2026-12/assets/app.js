(function () {
  var params = new URLSearchParams(location.search);
  if (params.has("bare")) document.body.classList.add("bare");

  function setView(view, scroll) {
    if (view !== "summary" && view !== "detail") view = "summary";
    document.body.dataset.view = view;
    document.querySelectorAll("[data-view-btn]").forEach(function (button) {
      button.setAttribute("aria-pressed", button.dataset.viewBtn === view ? "true" : "false");
    });
    if (scroll !== false) window.scrollTo({ top: 0, behavior: "auto" });
  }

  document.addEventListener("click", function (event) {
    var target = event.target.closest("[data-view-btn], [data-nav]");
    if (!target) return;
    var view = target.dataset.viewBtn || target.dataset.nav;
    if (!view) return;
    event.preventDefault();
    setView(view, true);
  });

  setView(params.get("view") || document.body.dataset.view || "summary", false);

  /* One shared illustrative series for all five design directions. */
  var HRV = [47.2, 45.8, 48.6, 44.2, 52.1, 54.3, 41.6, 43.9, 39.8, 47.3,
    55.2, 47.9, 60.0, 50.3, 52.6, 64.8, 70.6, 55.4, 58.8, 67.2,
    56.6, 61.4, 63.1, 58.3, 64.2, 66.0, 60.8, 55.8, 55.4, 62.6];
  var W = 600, H = 240, LEFT = 20, RIGHT = 574, TOP = 20, BOTTOM = 212;
  var MIN = 30, MAX = 72;
  var xs = HRV.map(function (_, i) { return LEFT + (RIGHT - LEFT) * i / (HRV.length - 1); });
  var ys = HRV.map(function (v) { return BOTTOM - (v - MIN) / (MAX - MIN) * (BOTTOM - TOP); });
  var lineD = xs.map(function (x, i) { return (i ? "L" : "M") + x.toFixed(1) + " " + ys[i].toFixed(1); }).join(" ");
  var areaD = lineD + " L" + xs[xs.length - 1].toFixed(1) + " " + BOTTOM + " L" + xs[0].toFixed(1) + " " + BOTTOM + " Z";
  var baseY = BOTTOM - (51.3 - MIN) / (MAX - MIN) * (BOTTOM - TOP);

  document.querySelectorAll("[data-hrv-chart]").forEach(function (svg) {
    var line = svg.querySelector("[data-chart-line]");
    var area = svg.querySelector("[data-chart-area]");
    var last = svg.querySelector("[data-chart-last]");
    var text = svg.querySelector("[data-chart-last-text]");
    var baseline = svg.querySelector("[data-chart-baseline]");
    if (line) line.setAttribute("d", lineD);
    if (area) area.setAttribute("d", areaD);
    if (last) { last.setAttribute("cx", xs[xs.length - 1]); last.setAttribute("cy", ys[ys.length - 1]); }
    if (text) { text.setAttribute("x", RIGHT - 2); text.setAttribute("y", ys[ys.length - 1] - 13); }
    if (baseline) { baseline.setAttribute("x1", LEFT); baseline.setAttribute("x2", RIGHT); baseline.setAttribute("y1", baseY); baseline.setAttribute("y2", baseY); }
  });
})();
