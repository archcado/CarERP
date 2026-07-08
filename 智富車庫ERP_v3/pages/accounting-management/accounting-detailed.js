"use strict";

/**
 * 銷售損益明細頁
 * 資料來源：../../assets/data/accounting/sales-accounting.json
 *
 * 頁面網址範例：
 * accounting-detailed.html?id=ACC-001
 *
 * 請使用 Live Server 或後端伺服器開啟頁面。
 */

const SALES_ACCOUNTING_URL =
  "../../assets/data/accounting/sales-accounting.json";

const PAYMENT_METHOD_LABELS = {
  CASH: "現金",
  BANK_TRANSFER: "銀行匯款",
  BANK_LOAN: "銀行貸款",
  LEASE: "企業租賃",
};

const ORDER_STATUS_LABELS = {
  DRAFT: "草稿",
  PENDING_CONFIRMATION: "待確認",
  CONFIRMED: "已確認",
  COMPLETED: "已成交",
  CANCELLED: "已取消",
};

const ACCOUNTING_STATUS_LABELS = {
  PENDING_REVIEW: "待覆核",
  CONFIRMED: "已確認",
  VOIDED: "已作廢",
};

document.addEventListener("DOMContentLoaded", initAccountingDetail);

async function initAccountingDetail() {
  const accountingId = getAccountingIdFromUrl();

  if (!accountingId) {
    renderErrorState(
      "缺少帳務編號，請從銷售損益列表點擊「查看」進入明細。",
    );
    return;
  }

  try {
    const records = await loadSalesAccountingRecords();
    const record = records.find(
      (item) => item.salesAccountingId === accountingId,
    );

    if (!record) {
      renderErrorState(`找不到帳務資料：${accountingId}`);
      return;
    }

    renderAccountingDetail(record);
    showDetailContent();
  } catch (error) {
    console.error("銷售損益明細載入失敗：", error);

    const message =
      window.location.protocol === "file:"
        ? "瀏覽器無法從 file:// 讀取 JSON，請使用 VS Code Live Server 開啟頁面。"
        : "明細資料載入失敗，請確認 JSON 路徑與檔案格式。";

    renderErrorState(message);
  }
}

async function loadSalesAccountingRecords() {
  const response = await fetch(SALES_ACCOUNTING_URL, {
    cache: "no-store",
  });

  if (!response.ok) {
    throw new Error(`HTTP ${response.status}`);
  }

  const payload = await response.json();

  if (!Array.isArray(payload)) {
    throw new TypeError("sales-accounting.json 的根節點必須是陣列");
  }

  return payload;
}

function renderAccountingDetail(record) {
  const vehicle = record.vehicleSnapshot ?? {};
  const vehicleName =
    [vehicle.brand, vehicle.model].filter(Boolean).join(" ") ||
    "未命名車輛";

  const acquisitionCost = toAmount(record.acquisitionCost);
  const preparationCost = toAmount(record.preparationCost);
  const commissionAmount = toAmount(record.commissionAmount);
  const saleAmount = toAmount(record.saleAmount);

  const calculatedGrossProfit =
    saleAmount - acquisitionCost - preparationCost;
  const grossProfit = Number.isFinite(Number(record.grossProfit))
    ? toAmount(record.grossProfit)
    : calculatedGrossProfit;

  const calculatedContributionProfit =
    grossProfit - commissionAmount;
  const contributionProfit = Number.isFinite(
    Number(record.contributionProfit),
  )
    ? toAmount(record.contributionProfit)
    : calculatedContributionProfit;

  const grossMarginRate =
    saleAmount > 0 ? (grossProfit / saleAmount) * 100 : 0;

  document.title = `智富車庫 ERP - ${record.salesAccountingId} 銷售損益明細`;

  setText("detail-title", `${vehicleName} 銷售損益明細`);
  setText(
    "detail-subtitle",
    [
      `車牌 ${vehicle.plateNumber ?? "—"}`,
      `帳務 ${record.salesAccountingId}`,
      `來源訂單 ${record.orderId ?? "—"}`,
    ].join(" · "),
  );

  renderVehicleSummary(record, vehicle, vehicleName);
  renderSourceOrder(record);
  renderAmountStructure(record);
  renderProfitSummary(
    grossProfit,
    contributionProfit,
    grossMarginRate,
  );
  renderLedger(
    createLedgerEntries(record, {
      acquisitionCost,
      preparationCost,
      commissionAmount,
      saleAmount,
    }),
  );
}

function renderVehicleSummary(record, vehicle, vehicleName) {
  setText("summary-vehicle-name", vehicleName);

  const meta = [
    vehicle.year ? `${vehicle.year} 年` : "",
    vehicle.plateNumber ?? "",
    vehicle.color ?? "",
  ]
    .filter(Boolean)
    .join("｜");

  setText("summary-vehicle-meta", meta || "車輛資料未完整");
  setText(
    "summary-vehicle-id",
    `車輛編號 ${record.vehicleId ?? "—"}`,
  );
  setText(
    "summary-sale-date",
    `成交日期 ${formatDate(record.transactionDate)}`,
  );

  const statusElement = getElement("summary-vehicle-status");

  if (statusElement) {
    statusElement.textContent =
      record.orderStatus === "CANCELLED" ? "已取消" : "已成交";
    statusElement.className =
      record.orderStatus === "CANCELLED"
        ? "erp-badge is-danger"
        : "erp-badge is-neutral";
  }

  const image = getElement("summary-vehicle-image");
  const imageWrap = getElement("summary-vehicle-image-wrap");
  const imageUrl = vehicle.imageUrl || vehicle.image || "";

  if (image && imageWrap && imageUrl) {
    image.hidden = false;
    image.src = imageUrl;
    imageWrap.classList.add("has-image");

    image.addEventListener(
      "error",
      () => {
        image.hidden = true;
        image.removeAttribute("src");
        imageWrap.classList.remove("has-image");
      },
      { once: true },
    );
  }

  const vehicleLink = getElement("vehicle-detail-link");

  if (vehicleLink) {
    vehicleLink.href =
      "../vehicle-management/vehicle-management-detail.html?id=" +
      encodeURIComponent(record.vehicleId ?? "");
  }
}

function renderSourceOrder(record) {
  const orderStatus =
    ORDER_STATUS_LABELS[record.orderStatus] ??
    record.orderStatus ??
    "—";

  setText("source-order-id", `訂單 ${record.orderId ?? "—"}`);
  setText("source-order-status", orderStatus);
  setText("source-customer", record.customerName ?? "—");
  setText(
    "source-payment",
    PAYMENT_METHOD_LABELS[record.paymentMethodCode] ??
      record.paymentMethodCode ??
      "—",
  );
  setText(
    "source-deposit",
    formatCurrency(record.depositAmount),
  );

  const orderStatusElement = getElement("source-order-status");

  if (orderStatusElement) {
    orderStatusElement.className = getOrderStatusClass(
      record.orderStatus,
    );
  }

  const orderLink = getElement("source-order-link");

  if (orderLink) {
    orderLink.href =
      "../order-management/order-management.html?order=" +
      encodeURIComponent(normalizeOrderId(record.orderId));
  }
}

function renderAmountStructure(record) {
  setText(
    "kpi-purchase",
    formatCurrency(record.acquisitionCost),
  );
  setText(
    "kpi-prep",
    formatCurrency(record.preparationCost),
  );
  setText(
    "kpi-commission",
    formatCurrency(record.commissionAmount),
  );
  setText("kpi-price", formatCurrency(record.saleAmount));
  setText(
    "kpi-salesperson",
    [
      record.salespersonName ?? "未指派",
      record.salespersonId ?? "—",
    ].join("｜"),
  );
}

function renderProfitSummary(
  grossProfit,
  contributionProfit,
  grossMarginRate,
) {
  setText(
    "summary-gross-profit",
    formatCurrency(grossProfit),
  );
  setText(
    "summary-contribution-profit",
    formatCurrency(contributionProfit),
  );
  setText(
    "kpi-margin-rate",
    `${grossMarginRate.toFixed(1)}%`,
  );
}

function createLedgerEntries(record, amounts) {
  const date = formatDate(record.transactionDate);
  const salesperson = record.salespersonName ?? "未指派";
  const orderId = record.orderId ?? "—";

  return [
    {
      date,
      item: "收車成本",
      type: "expense",
      amount: amounts.acquisitionCost,
      handler: "採購管理",
      note: "由採購案件正式成本帶入",
    },
    {
      date,
      item: "整備成本",
      type: "expense",
      amount: amounts.preparationCost,
      handler: "整備管理",
      note: "已完成整備費用彙總",
    },
    {
      date,
      item: "業務獎金",
      type: "expense",
      amount: amounts.commissionAmount,
      handler: `業務：${salesperson}`,
      note: `依 ${orderId} 成交結果核算`,
    },
    {
      date,
      item: "實際售價",
      type: "income",
      amount: amounts.saleAmount,
      handler: `業務：${salesperson}`,
      note: `由 ${orderId} 成交金額帶入`,
    },
  ].filter((entry) => entry.amount !== 0);
}

function renderLedger(entries) {
  const body = getElement("ledger-body");

  if (!body) {
    return;
  }

  if (!entries.length) {
    body.innerHTML = `
      <tr>
        <td
          class="py-10 px-4 text-center text-on-surface-variant"
          colspan="7"
        >
          此筆帳務尚無損益明細
        </td>
      </tr>
    `;

    setText("total-expense", formatCurrency(0));
    setText("total-income", formatCurrency(0));
    setText("total-balance", formatCurrency(0));
    return;
  }

  let runningBalance = 0;
  let totalExpense = 0;
  let totalIncome = 0;

  body.innerHTML = entries
    .map((entry) => {
      const isExpense = entry.type === "expense";
      const amount = toAmount(entry.amount);

      if (isExpense) {
        totalExpense += amount;
        runningBalance -= amount;
      } else {
        totalIncome += amount;
        runningBalance += amount;
      }

      return `
        <tr
          class="ledger-row border-b border-surface-border hover:bg-surface-container-low/30 transition-colors"
        >
          <td class="py-3 px-4 whitespace-nowrap">
            ${escapeHtml(entry.date)}
          </td>
          <td class="py-3 px-4 font-medium whitespace-nowrap">
            ${escapeHtml(entry.item)}
          </td>
          <td
            class="py-3 px-4 text-right font-semibold ledger-expense whitespace-nowrap tabular-nums"
          >
            ${isExpense ? escapeHtml(formatCurrency(amount)) : "—"}
          </td>
          <td
            class="py-3 px-4 text-right font-semibold ledger-income whitespace-nowrap tabular-nums"
          >
            ${!isExpense ? escapeHtml(formatCurrency(amount)) : "—"}
          </td>
          <td
            class="py-3 px-4 text-right font-semibold whitespace-nowrap tabular-nums"
          >
            ${escapeHtml(formatCurrency(runningBalance))}
          </td>
          <td class="py-3 px-4 whitespace-nowrap">
            ${escapeHtml(entry.handler)}
          </td>
          <td class="py-3 px-4 text-on-surface-variant">
            ${escapeHtml(entry.note)}
          </td>
        </tr>
      `;
    })
    .join("");

  setText("total-expense", formatCurrency(totalExpense));
  setText("total-income", formatCurrency(totalIncome));
  setText(
    "total-balance",
    formatCurrency(totalIncome - totalExpense),
  );
}

function showDetailContent() {
  const loadState = getElement("detail-load-state");

  if (loadState) {
    loadState.hidden = true;
  }

  document
    .querySelectorAll("[data-detail-content]")
    .forEach((element) => {
      element.hidden = false;
    });
}

function renderErrorState(message) {
  const state = getElement("detail-load-state");
  const messageElement = getElement("detail-load-message");

  if (state) {
    state.hidden = false;
    state.setAttribute("role", "alert");
  }

  if (messageElement) {
    messageElement.textContent = message;
    messageElement.classList.add("text-error");
  }

  const icon = state?.querySelector(".material-symbols-outlined");

  if (icon) {
    icon.textContent = "error";
    icon.classList.remove("text-gold-accent");
    icon.classList.add("text-error");
  }

  document
    .querySelectorAll("[data-detail-content]")
    .forEach((element) => {
      element.hidden = true;
    });
}

function getAccountingIdFromUrl() {
  return new URLSearchParams(window.location.search).get("id");
}

function getOrderStatusClass(status) {
  switch (status) {
    case "COMPLETED":
    case "CONFIRMED":
      return "erp-badge is-success";
    case "PENDING_CONFIRMATION":
    case "DRAFT":
      return "erp-badge is-warning";
    case "CANCELLED":
      return "erp-badge is-danger";
    default:
      return "erp-badge is-neutral";
  }
}

function normalizeOrderId(orderId) {
  return String(orderId ?? "").replaceAll("-", "");
}

function formatCurrency(value) {
  return `NT$ ${toAmount(value).toLocaleString("zh-TW")}`;
}

function formatDate(value) {
  const text = String(value ?? "");
  const match = text.match(/^(\d{4})-(\d{2})-(\d{2})$/);

  if (!match) {
    return text || "—";
  }

  return `${match[1]}/${match[2]}/${match[3]}`;
}

function toAmount(value) {
  const amount = Number(value);
  return Number.isFinite(amount) ? amount : 0;
}

function setText(id, value) {
  const element = getElement(id);

  if (element) {
    element.textContent = value;
  }
}

function getElement(id) {
  return document.getElementById(id);
}

function escapeHtml(value) {
  return String(value ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#039;");
}
