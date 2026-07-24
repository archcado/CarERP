(() => {
  "use strict";

  let vehicleStatusChart = null;
  let roleTrendChart = null;
  const VEHICLE_COLORS = ["#8DA399", "#D9A15B", "#6E5A52"];
  const TREND_COLORS = {
    gold: "#B9823D",
    success: "#718C80",
    error: "#BA5A56",
    neutral: "#6E5A52",
  };

  function normalizeCount(value) {
    const count = Number(value);
    return Number.isFinite(count) && count > 0 ? count : 0;
  }

  function renderVehicleStatus(metrics = {}) {
    const canvas = document.getElementById("vehicle-status-chart");
    if (!canvas || typeof window.Chart === "undefined") return;
    const values = [normalizeCount(metrics.stockVehicles), normalizeCount(metrics.preparingVehicles), normalizeCount(metrics.soldVehicles)];
    const hasData = values.some((value) => value > 0);
    if (vehicleStatusChart) vehicleStatusChart.destroy();
    vehicleStatusChart = new window.Chart(canvas, {
      type: "doughnut",
      data: {
        labels: hasData ? ["販售中", "整備中", "已成交"] : ["尚無資料"],
        datasets: [{ data: hasData ? values : [1], backgroundColor: hasData ? VEHICLE_COLORS : ["#E8E1DE"], borderColor: "#FFFFFF", borderWidth: 4, hoverOffset: hasData ? 5 : 0 }],
      },
      options: {
        responsive: true, maintainAspectRatio: false, cutout: "70%", animation: { duration: 350 },
        plugins: { legend: { display: false }, tooltip: { enabled: hasData, callbacks: { label: (context) => ` ${context.label}：${context.parsed.toLocaleString("zh-TW")} 輛` } } },
      },
    });
  }

  function destroyRoleTrend() {
    if (roleTrendChart) {
      roleTrendChart.destroy();
      roleTrendChart = null;
    }
  }

  function renderRoleTrend({ labels = [], datasets = [] } = {}) {
    const canvas = document.getElementById("role-trend-chart");
    if (!canvas || typeof window.Chart === "undefined") return;
    destroyRoleTrend();
    roleTrendChart = new window.Chart(canvas, {
      type: "line",
      data: {
        labels,
        datasets: datasets.map((dataset) => ({
          label: dataset.label,
          data: dataset.values,
          borderColor: TREND_COLORS[dataset.tone] || TREND_COLORS.neutral,
          backgroundColor: `${TREND_COLORS[dataset.tone] || TREND_COLORS.neutral}1A`,
          borderWidth: 2,
          pointRadius: 3,
          pointHoverRadius: 5,
          tension: 0.35,
          fill: false,
          unit: dataset.unit || "currency",
          yAxisID: dataset.unit === "count" ? "yCount" : "y",
        })),
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        interaction: { mode: "index", intersect: false },
        scales: {
          x: { grid: { display: false }, ticks: { color: "#817570", font: { size: 10, weight: "600" } } },
          y: { beginAtZero: true, position: "left", grid: { color: "#EBE1D980" }, ticks: { color: "#817570", font: { size: 10 }, callback: (value) => Number(value) >= 10000 ? `${Number(value) / 10000}萬` : Number(value).toLocaleString("zh-TW") } },
          yCount: { beginAtZero: true, position: "right", grid: { drawOnChartArea: false }, ticks: { color: "#718C80", font: { size: 10 }, precision: 0, callback: (value) => `${Number(value).toLocaleString("zh-TW")} 筆` } },
        },
        plugins: {
          legend: { position: "bottom", labels: { usePointStyle: true, pointStyle: "circle", boxWidth: 7, boxHeight: 7, color: "#4F4541", padding: 16, font: { size: 11, weight: "600" } } },
          tooltip: { callbacks: { label: (context) => context.dataset.unit === "count"
            ? ` ${context.dataset.label}：${Number(context.parsed.y || 0).toLocaleString("zh-TW")} 筆`
            : ` ${context.dataset.label}：NT$ ${Number(context.parsed.y || 0).toLocaleString("zh-TW")}` } },
        },
      },
    });
  }

  window.ErpDashboardCharts = Object.freeze({ renderVehicleStatus, renderRoleTrend, destroyRoleTrend });
})();
