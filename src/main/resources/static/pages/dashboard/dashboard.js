(() => {
  "use strict";

  const LOGIN_URL = "../login/login.html";
  const USER_STORAGE_KEY = "carErpCurrentUser";
  const DASHBOARD_API = "/api/dashboard";

  const ROLE_META = {
    ADMIN: {
      icon: "monitoring",
      title: "營運決策摘要",
      description: "以成交案件與成交金額掌握所選月份的整體營運表現。",
      link: "../sales-center/sales-center.html",
      linkLabel: "查看業務中心",
    },
    ACCOUNTING: {
      icon: "account_balance_wallet",
      title: "本月帳務摘要",
      description: "彙整所選月份的實際收款與支出，並比較近六個月現金流。",
      link: "../accounting-management/accounting-management.html",
      linkLabel: "查看帳務管理",
    },
    SALES: {
      icon: "task_alt",
      title: "我的工作摘要",
      description: "聚焦今日與逾期的客戶追蹤，掌握最近七日待辦。",
      link: "../sales-center/salesperson-customers.html",
      linkLabel: "開啟客戶工作台",
    },
  };

  const METRIC_TONES = {
    gold: { icon: "dashboard-metric--gold", value: "dashboard-metric-value--gold" },
    success: { icon: "dashboard-metric--success", value: "dashboard-metric-value--success" },
    error: { icon: "dashboard-metric--error", value: "dashboard-metric-value--error" },
    neutral: { icon: "dashboard-metric--neutral", value: "dashboard-metric-value--neutral" },
  };

  function escapeHtml(value) {
    return String(value ?? "").replace(/[&<>"']/g, (char) => ({
      "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#039;",
    })[char]);
  }

  function getCurrentUser() {
    const raw = sessionStorage.getItem(USER_STORAGE_KEY) || localStorage.getItem(USER_STORAGE_KEY);
    if (!raw) return null;
    try { return JSON.parse(raw); } catch (_) { return null; }
  }

  function normalizeRole(value) {
    const role = String(value || "").trim().toUpperCase();
    return ROLE_META[role] ? role : "ADMIN";
  }

  function toNumber(value) {
    const number = Number(value);
    return Number.isFinite(number) ? number : 0;
  }

  function formatNumber(value) {
    return toNumber(value).toLocaleString("zh-TW");
  }

  function formatCurrency(value) {
    return `NT$ ${toNumber(value).toLocaleString("zh-TW")}`;
  }

  function formatPeriod(period) {
    return String(period || "").replace("-", "/") || "—";
  }

  function setPeriodLabels(period) {
    const label = formatPeriod(period);
    ["role-panel-period", "order-panel-period"].forEach((id) => {
      document.getElementById(id).textContent = label;
    });
  }

  function setText(id, value) {
    const element = document.getElementById(id);
    if (element) element.textContent = formatNumber(value);
  }

  function localDateKey(date) {
    return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, "0")}-${String(date.getDate()).padStart(2, "0")}`;
  }

  function startOfDay(date) {
    const result = new Date(date);
    result.setHours(0, 0, 0, 0);
    return result;
  }

  function addDays(date, count) {
    const result = new Date(date);
    result.setDate(result.getDate() + count);
    return result;
  }

  function previousPeriods(period, count) {
    const [year, month] = period.split("-").map(Number);
    return Array.from({ length: count }, (_, index) => {
      const date = new Date(year, month - count + index, 1);
      return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, "0")}`;
    });
  }

  async function fetchJson(url) {
    const response = await fetch(url, { headers: { Accept: "application/json" } });
    if (!response.ok) throw new Error(`${url} 載入失敗 (${response.status})`);
    return response.json();
  }

  function metricCard({ label, description, value, unit = "", icon, tone = "neutral" }) {
    const classes = METRIC_TONES[tone] || METRIC_TONES.neutral;
    return `<article class="dashboard-metric-card ${classes.icon}">
      <div class="dashboard-metric-head">
        <div class="min-w-0">
          <h4>${escapeHtml(label)}</h4>
          <p>${escapeHtml(description)}</p>
        </div>
        <span class="material-symbols-outlined" aria-hidden="true">${escapeHtml(icon)}</span>
      </div>
      <div class="dashboard-metric-value ${classes.value}">${escapeHtml(value)}${unit ? `<small>${escapeHtml(unit)}</small>` : ""}</div>
    </article>`;
  }

  function setRoleHeader(role) {
    const meta = ROLE_META[role];
    document.getElementById("role-panel-icon").textContent = meta.icon;
    document.getElementById("role-panel-title").textContent = meta.title;
    document.getElementById("role-panel-description").textContent = meta.description;
  }

  function renderRoleLayout(role, cards, bodyHtml) {
    const meta = ROLE_META[role];
    setRoleHeader(role);
    document.getElementById("role-panel-content").innerHTML = `
      <div class="dashboard-metric-grid">${cards.map(metricCard).join("")}</div>
      ${bodyHtml}
      <a class="dashboard-panel-link" href="${escapeHtml(meta.link)}">
        ${escapeHtml(meta.linkLabel)}
        <span class="material-symbols-outlined" aria-hidden="true">arrow_forward</span>
      </a>`;
  }

  function renderAdmin(summary, history) {
    const cards = [
      { label: "本月成交", description: "本月完成交易案件", value: formatNumber(summary.overview?.completedOrders), unit: "筆", icon: "task_alt", tone: "success" },
      { label: "成交金額", description: "本月認列銷售金額", value: formatCurrency(summary.admin?.monthlyRecognizedRevenue), icon: "payments", tone: "gold" },
    ];
    renderRoleLayout("ADMIN", cards, `<div class="dashboard-chart-card"><div class="dashboard-chart-heading"><div><h4>近六個月成交趨勢</h4><p>成交金額與成交案件</p></div></div><div class="dashboard-trend-wrap"><canvas id="role-trend-chart"></canvas></div></div>`);
    window.ErpDashboardCharts?.renderRoleTrend({
      labels: history.map((item) => formatPeriod(item.period)),
      datasets: [
        { label: "成交金額", values: history.map((item) => toNumber(item.admin?.monthlyRecognizedRevenue)), tone: "gold", unit: "currency" },
        { label: "成交案件", values: history.map((item) => toNumber(item.overview?.completedOrders)), tone: "success", unit: "count" },
      ],
    });
  }

  function renderAccounting(summary, history) {
    const cards = [
      { label: "本月收款", description: "本月實際入帳金額", value: formatCurrency(summary.accounting?.monthlyReceipts), icon: "price_check", tone: "success" },
      { label: "本月支出", description: "採購及相關支出", value: formatCurrency(summary.accounting?.monthlyExpenses), icon: "payments", tone: "error" },
    ];
    renderRoleLayout("ACCOUNTING", cards, `<div class="dashboard-chart-card"><div class="dashboard-chart-heading"><div><h4>近六個月收支趨勢</h4><p>依實際入帳與支付日期統計</p></div></div><div class="dashboard-trend-wrap"><canvas id="role-trend-chart"></canvas></div></div>`);
    window.ErpDashboardCharts?.renderRoleTrend({
      labels: history.map((item) => formatPeriod(item.period)),
      datasets: [
        { label: "收款", values: history.map((item) => toNumber(item.accounting?.monthlyReceipts)), tone: "success", unit: "currency" },
        { label: "支出", values: history.map((item) => toNumber(item.accounting?.monthlyExpenses)), tone: "error", unit: "currency" },
      ],
    });
  }

  function followUpDate(item) {
    const date = item?.scheduledAt ? new Date(item.scheduledAt) : null;
    return date && !Number.isNaN(date.getTime()) ? date : null;
  }

  function renderSales(followUps, salespersonId) {
    const now = new Date();
    const today = startOfDay(now);
    const tomorrow = addDays(today, 1);
    const scheduled = followUps.filter((item) => String(item.status || "").toLowerCase() === "scheduled");
    const cards = [
      { label: "今日待聯絡", description: "今天排定的追蹤事項", value: scheduled.filter((item) => { const date = followUpDate(item); return date && date >= today && date < tomorrow; }).length, unit: "筆", icon: "today", tone: "gold" },
      { label: "逾期追蹤", description: "已超過排定時間未完成", value: scheduled.filter((item) => { const date = followUpDate(item); return date && date < today; }).length, unit: "筆", icon: "notification_important", tone: "error" },
    ];
    const sevenDaysLater = addDays(today, 7);
    const upcoming = scheduled
      .filter((item) => { const date = followUpDate(item); return date && date >= today && date < sevenDaysLater; })
      .sort((a, b) => followUpDate(a) - followUpDate(b))
      .slice(0, 4);
    const body = upcoming.length
      ? `<div class="dashboard-task-card"><div class="dashboard-chart-heading"><div><h4>最近七日待辦</h4><p>依排定時間排序</p></div><span class="dashboard-task-count">${upcoming.length} 筆</span></div><div class="dashboard-task-list">${upcoming.map((item) => `<a href="../sales-center/salesperson-customers.html?salespersonId=${encodeURIComponent(salespersonId)}" class="dashboard-task-row"><span class="dashboard-task-date">${escapeHtml(new Intl.DateTimeFormat("zh-TW", { month: "2-digit", day: "2-digit" }).format(followUpDate(item)))}</span><span class="dashboard-task-main"><strong>${escapeHtml(item.purpose || item.followUpType || "客戶追蹤")}</strong><small>客戶 ${escapeHtml(item.customerId || "—")}</small></span><span class="material-symbols-outlined">chevron_right</span></a>`).join("")}</div></div>`
      : `<div class="dashboard-empty-state"><span class="material-symbols-outlined">event_available</span><strong>最近七日沒有排定待辦</strong><p>可前往客戶工作台安排追蹤事項。</p></div>`;
    renderRoleLayout("SALES", cards, body);
    window.ErpDashboardCharts?.destroyRoleTrend();
  }

  async function loadSalesPanel() {
    const profile = await fetchJson("/api/sales/me");
    const salespersonId = String(profile.salespersonId || "").trim();
    if (!salespersonId) throw new Error("找不到登入業務編號");
    const payload = await fetchJson(`/api/sales/salespersons/${encodeURIComponent(salespersonId)}/follow-ups`);
    renderSales(Array.isArray(payload.customerFollowUps) ? payload.customerFollowUps : [], salespersonId);
  }

  function renderSharedSummary(summary) {
    setText("stock-vehicles", summary.vehicles?.stockVehicles);
    setText("preparing-vehicles", summary.vehicles?.preparingVehicles);
    setText("sold-vehicles", summary.vehicles?.soldVehicles);
    const total = toNumber(summary.vehicles?.stockVehicles) + toNumber(summary.vehicles?.preparingVehicles) + toNumber(summary.vehicles?.soldVehicles);
    setText("vehicle-total", total);
    setText("monthly-created-orders", summary.orders?.monthlyCreatedOrders);
    setText("pending-orders", summary.orders?.pendingOrders);
    setText("order-status-pending", summary.orders?.pendingOrders);
    setText("order-status-completed", summary.orders?.monthlyCompletedOrders);
    setText("order-status-cancelled", summary.orders?.monthlyCancelledOrders);
    window.ErpDashboardCharts?.renderVehicleStatus(summary.vehicles);
  }

  async function loadDashboard(user, period) {
    const role = normalizeRole(user.role);
    const summary = await fetchJson(`${DASHBOARD_API}?period=${period}`);
    setPeriodLabels(summary.period);
    renderSharedSummary(summary);

    try {
      if (role === "SALES") {
        await loadSalesPanel();
        return;
      }

      const periods = previousPeriods(period, 6);
      const history = await Promise.all(periods.map((item) => item === period ? Promise.resolve(summary) : fetchJson(`${DASHBOARD_API}?period=${item}`)));
      if (role === "ACCOUNTING") renderAccounting(summary, history);
      else renderAdmin(summary, history);
    } catch (error) {
      showRolePanelError(error);
    }
  }

  function renderLoading(role) {
    setRoleHeader(role);
    document.getElementById("role-panel-content").innerHTML = `<div class="dashboard-loading" aria-label="資料載入中"><span></span><span></span><span></span><span></span></div>`;
  }

  function showLoadError(error) {
    console.error(error);
    document.getElementById("role-panel-content").innerHTML = `<div class="dashboard-empty-state dashboard-empty-state--error"><span class="material-symbols-outlined">error</span><strong>無法載入儀表板</strong><p>請確認後端服務及資料庫連線後重新整理。</p><button type="button" onclick="window.location.reload()">重新載入</button></div>`;
  }

  function showRolePanelError(error) {
    console.error(error);
    window.ErpDashboardCharts?.destroyRoleTrend();
    document.getElementById("role-panel-content").innerHTML = `<div class="dashboard-empty-state dashboard-empty-state--error"><span class="material-symbols-outlined">error</span><strong>角色摘要暫時無法載入</strong><p>其他營運摘要與車況仍可正常查看，請稍後重試。</p><button type="button" id="role-panel-retry">重新載入此頁</button></div>`;
    document.getElementById("role-panel-retry")?.addEventListener("click", () => window.location.reload());
  }

  const currentUser = getCurrentUser();
  if (!currentUser) {
    window.location.replace(LOGIN_URL);
    return;
  }
  const role = normalizeRole(currentUser.role);
  const periodInput = document.getElementById("dashboard-period");
  const periodTrigger = document.getElementById("dashboard-period-trigger");
  const periodLabel = document.getElementById("dashboard-period-label");
  const periodPanel = document.getElementById("dashboard-period-panel");
  const periodYearLabel = document.getElementById("dashboard-period-year");
  const periodMonths = document.getElementById("dashboard-period-months");
  const resetButton = document.getElementById("dashboard-period-reset");
  const now = new Date();
  const currentPeriod = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, "0")}`;
  periodInput.value = currentPeriod;
  let pickerYear = now.getFullYear();

  function closePeriodPicker() {
    periodPanel.hidden = true;
    periodTrigger.setAttribute("aria-expanded", "false");
  }

  function renderPeriodPicker() {
    const selectedPeriod = periodInput.value || currentPeriod;
    periodLabel.textContent = formatPeriod(selectedPeriod);
    periodYearLabel.textContent = String(pickerYear);
    periodMonths.innerHTML = Array.from({ length: 12 }, (_, index) => {
      const month = String(index + 1).padStart(2, "0");
      const value = `${pickerYear}-${month}`;
      const disabled = value > currentPeriod;
      return `<button type="button" data-period="${value}"${disabled ? " disabled" : ""}${value === selectedPeriod ? ' aria-current="true"' : ""}>${index + 1}月</button>`;
    }).join("");
    document.getElementById("dashboard-period-next-year").disabled = pickerYear >= now.getFullYear();
  }

  function selectPeriod(period, forceRefresh = false) {
    if (!period || period > currentPeriod) {
      closePeriodPicker();
      return;
    }
    if (period === periodInput.value) {
      closePeriodPicker();
      if (forceRefresh) refreshDashboard().catch(showLoadError);
      return;
    }
    periodInput.value = period;
    renderPeriodPicker();
    closePeriodPicker();
    refreshDashboard().catch(showLoadError);
  }

  async function refreshDashboard() {
    setPeriodLabels(periodInput.value || currentPeriod);
    renderLoading(role);
    await loadDashboard(currentUser, periodInput.value || currentPeriod);
  }

  document.getElementById("dashboard-period-form").addEventListener("submit", (event) => event.preventDefault());
  periodTrigger.addEventListener("click", () => {
    periodPanel.hidden = !periodPanel.hidden;
    periodTrigger.setAttribute("aria-expanded", String(!periodPanel.hidden));
    if (!periodPanel.hidden) {
      pickerYear = Number((periodInput.value || currentPeriod).slice(0, 4));
      renderPeriodPicker();
    }
  });
  document.getElementById("dashboard-period-prev-year").addEventListener("click", () => {
    pickerYear -= 1;
    renderPeriodPicker();
  });
  document.getElementById("dashboard-period-next-year").addEventListener("click", () => {
    if (pickerYear < now.getFullYear()) {
      pickerYear += 1;
      renderPeriodPicker();
    }
  });
  periodMonths.addEventListener("click", (event) => {
    selectPeriod(event.target.closest("[data-period]")?.dataset.period);
  });
  document.addEventListener("click", (event) => {
    if (!event.target.closest(".dashboard-month-picker")) closePeriodPicker();
  });
  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape") closePeriodPicker();
  });
  resetButton.addEventListener("click", () => {
    selectPeriod(currentPeriod, true);
  });
  renderPeriodPicker();
  refreshDashboard().catch(showLoadError);
})();
