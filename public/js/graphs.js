const LABEL_HEIGHT = 16;
// Reads the style options (CSS custom properties) that apply to one canvas.
// The canvas is used, so a style for one widget also works for its graph.
function readStyle(canvas) {
  const computed = getComputedStyle(canvas);
  const read = (name) => computed.getPropertyValue(name).trim();
  return {
    line: read('--pd-graph-line'),
    fill: read('--pd-graph-fill'),
    subtitle: read('--pd-subtitle-color'),
    font: computed.fontFamily
  };
}
// Reads the style again and updates the colors of one chart.
function applyStyle(chart) {
  chart.$pulsedeck = readStyle(chart.canvas);
  const dataset = chart.data.datasets[0];
  dataset.borderColor = chart.$pulsedeck.line;
  dataset.backgroundColor = chart.$pulsedeck.fill;
  chart.update('none');
}
// Draws the max value above the line area and the min value below it, at the left edge.
// The Y axis is hidden, so it takes no width and the line never goes over the labels.
const minMaxLabels = {
  id: 'minMaxLabels',
  // The chart draws once while it is created, so the style must be read before that.
  beforeInit(chart) {
    chart.$pulsedeck = readStyle(chart.canvas);
  },
  afterDraw(chart) {
    const { ctx, chartArea, scales: { y } } = chart;
    const unit = chart.canvas.dataset.unit;
    const format = (v) => `${Number(v.toFixed(2))} ${unit}`;
    ctx.save();
    const style = chart.$pulsedeck;
    ctx.font = `12px ${style.font}`;
    ctx.fillStyle = style.subtitle;
    ctx.textBaseline = 'bottom';
    ctx.fillText(format(y.max), chartArea.left, chartArea.top - 2);
    ctx.textBaseline = 'top';
    ctx.fillText(format(y.min), chartArea.left, chartArea.bottom + 2);
    ctx.restore();
  }
};
// Chart.js treats undefined as "scale automatically".
const range = (v) => (v === undefined ? undefined : Number(v));
const graphs = [];
for (const canvas of document.querySelectorAll('canvas[data-graph]')) {
  const readings = Number(canvas.dataset.readings);
  const style = readStyle(canvas);
  const chart = new Chart(canvas, {
    type: 'line',
    data: {
      labels: new Array(readings).fill(''),
      datasets: [{
        data: new Array(readings).fill(null),
        borderColor: style.line, backgroundColor: style.fill, fill: true,
        borderWidth: 2, pointRadius: 0, tension: 0
      }]
    },
    plugins: [minMaxLabels],
    options: {
      animation: false,
      responsive: true,
      maintainAspectRatio: false,
      layout: { padding: { top: LABEL_HEIGHT, bottom: LABEL_HEIGHT } },
      plugins: { legend: { display: false }, tooltip: { enabled: false } },
      scales: { x: { display: false }, y: { display: false, min: range(canvas.dataset.min), max: range(canvas.dataset.max) } }
    }
  });
  graphs.push({ id: canvas.dataset.graph, chart });
}
document.addEventListener('pulsedeck:values', (event) => {
  const values = event.detail;
  for (const { id, chart } of graphs) {
    if (!(id in values)) continue;
    const data = chart.data.datasets[0].data;
    data.push(values[id]);
    data.shift();
    chart.update('none');
  }
});
document.addEventListener('pulsedeck:style', () => {
  for (const { chart } of graphs) applyStyle(chart);
});
