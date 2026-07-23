import assert from "node:assert/strict";
import fs from "node:fs";
import vm from "node:vm";

let capturedConfig;
const canvas = {};
const window = {
  Chart: class {
    constructor(_canvas, config) {
      capturedConfig = config;
    }

    destroy() {}
  },
};
const document = {
  getElementById(id) {
    return id === "role-trend-chart" ? canvas : null;
  },
};

const source = fs.readFileSync(
  new URL("../pages/dashboard/dashboard-chart.js", import.meta.url),
  "utf8",
);
vm.runInNewContext(source, { window, document });

window.ErpDashboardCharts.renderRoleTrend({
  labels: ["2026/02"],
  datasets: [
    { label: "成交金額", values: [5670000], tone: "gold", unit: "currency" },
    { label: "成交案件", values: [5], tone: "success", unit: "count" },
  ],
});

assert.equal(capturedConfig.data.datasets[0].yAxisID, "y");
assert.equal(capturedConfig.data.datasets[1].yAxisID, "yCount");
assert.ok(capturedConfig.options.scales.yCount);

const tooltip = capturedConfig.options.plugins.tooltip.callbacks.label;
assert.equal(
  tooltip({ dataset: capturedConfig.data.datasets[0], parsed: { y: 5670000 } }),
  " 成交金額：NT$ 5,670,000",
);
assert.equal(
  tooltip({ dataset: capturedConfig.data.datasets[1], parsed: { y: 5 } }),
  " 成交案件：5 筆",
);

console.log("Dashboard chart regression checks passed.");
