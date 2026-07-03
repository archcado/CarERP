import {
  getEmployeeById,
  getEmployeeSalesSummary,
  getEmployees,
  getSalesCenterSummary,
  validateSalesDataIntegrity,
} from "../../assets/js/services/sales-data-service.js";

const state = {
  employees: [],
  rowViewModels: [],
  employeeMap: new Map(),
  salespersonFormMode: "create",
  editingSalespersonId: null,
  lastTriggerButton: null,
};

const currencyFormatter = new Intl.NumberFormat("zh-TW", {
  style: "currency",
  currency: "TWD",
  maximumFractionDigits: 0,
});

function setText(id, value) {
  const element = document.getElementById(id);
  if (!element) return;
  element.textContent = value;
}

function formatCurrency(value) {
  if (typeof value !== "number" || Number.isNaN(value)) {
    return "—";
  }
  return currencyFormatter.format(value);
}

function normalizeDateForInput(value) {
  if (!value) return "";
  const dateValue = new Date(value);
  if (Number.isNaN(dateValue.getTime())) return "";
  return dateValue.toISOString().slice(0, 10);
}

function buildCustomersPageUrl(employeeId) {
  return `./salesperson-customers.html?salespersonId=${encodeURIComponent(employeeId)}`;
}

function buildEmployeeRowViewModel(employee, summary) {
  return {
    employeeId: employee.employeeId,
    employeeCode: employee.employeeCode,
    name: employee.name,
    employmentStatus: employee.employmentStatus,
    currentCustomerCount: summary?.currentAssignedCustomerCount ?? 0,
    monthlyClosedDealCount: summary?.monthlyWonOpportunityCount ?? 0,
    monthlyClosedAmount: summary?.monthlyWonAmount ?? 0,
  };
}

async function buildEmployeeRowViewModels(employees) {
  const summaries = await Promise.all(
    employees.map((employee) => getEmployeeSalesSummary(employee.employeeId)),
  );
  const summaryMap = new Map(
    summaries.map((summary) => [summary.employeeId, summary]),
  );

  return employees.map((employee) =>
    buildEmployeeRowViewModel(employee, summaryMap.get(employee.employeeId)),
  );
}

function updateSalesCenterKpis(summary) {
  setText("totalSalespersonsKpi", String(summary.totalEmployeeCount ?? 0));
  setText("monthlyWonVehiclesKpi", String(summary.monthlyWonVehicleCount ?? 0));
  setText("monthlyWonAmountKpi", formatCurrency(summary.monthlyWonAmount ?? 0));
  setText("monthlyCommissionKpi", "—");
}

function renderSalespersonRows() {
  const tableBody = document.getElementById("salespersonTableBody");
  if (!tableBody) return;

  tableBody.replaceChildren();

  for (const row of state.rowViewModels) {
    const tr = document.createElement("tr");
    tr.className = "hover:bg-surface-container-low/50 transition-colors";

    const idCell = document.createElement("td");
    idCell.className = "font-body-md text-body-md py-4 px-6 text-primary font-medium";
    idCell.textContent = row.employeeCode || row.employeeId;

    const nameCell = document.createElement("td");
    nameCell.className = "py-4 px-6";
    const nameSpan = document.createElement("span");
    nameSpan.className = "font-label-md text-label-md text-sidebar-bg";
    nameSpan.textContent = row.name;
    nameCell.appendChild(nameSpan);

    const customerCountCell = document.createElement("td");
    customerCountCell.className = "py-4 px-6 font-body-sm text-body-sm text-on-surface";
    customerCountCell.textContent = `${row.currentCustomerCount} 人`;

    const wonCountCell = document.createElement("td");
    wonCountCell.className = "py-4 px-6 font-body-sm text-body-sm text-on-surface";
    wonCountCell.textContent = `${row.monthlyClosedDealCount} 輛`;

    const amountCell = document.createElement("td");
    amountCell.className = "py-4 px-6 font-body-sm text-body-sm text-on-surface";
    amountCell.textContent = formatCurrency(row.monthlyClosedAmount);

    const actionCell = document.createElement("td");
    actionCell.className = "py-4 px-6 text-right";
    const actionWrapper = document.createElement("div");
    actionWrapper.className = "erp-table-actions";

    const viewButton = document.createElement("button");
    viewButton.type = "button";
    viewButton.className = "erp-btn-sm is-secondary";
    viewButton.dataset.action = "view-customers";
    viewButton.dataset.employeeId = row.employeeId;
    viewButton.textContent = "查看客戶";

    const editButton = document.createElement("button");
    editButton.type = "button";
    editButton.className = "erp-btn-sm is-secondary";
    editButton.dataset.action = "edit-salesperson";
    editButton.dataset.employeeId = row.employeeId;
    editButton.textContent = "編輯";

    const deleteButton = document.createElement("button");
    deleteButton.type = "button";
    deleteButton.className = "erp-btn-sm is-primary";
    deleteButton.disabled = true;
    deleteButton.textContent = "刪除";

    actionWrapper.appendChild(viewButton);
    actionWrapper.appendChild(editButton);
    actionWrapper.appendChild(deleteButton);
    actionCell.appendChild(actionWrapper);

    tr.appendChild(idCell);
    tr.appendChild(nameCell);
    tr.appendChild(customerCountCell);
    tr.appendChild(wonCountCell);
    tr.appendChild(amountCell);
    tr.appendChild(actionCell);
    tableBody.appendChild(tr);
  }
}

function setCreateModeDefaults() {
  const form = document.getElementById("salespersonForm");
  const modalTitle = document.getElementById("salespersonModalTitle");
  const submitButton = document.getElementById("salespersonSubmitButton");
  const businessIdInput = document.getElementById("businessId");
  if (!form || !modalTitle || !submitButton || !businessIdInput) return;

  state.salespersonFormMode = "create";
  state.editingSalespersonId = null;
  form.reset();
  modalTitle.textContent = "新增業務人員";
  submitButton.textContent = "新增";
  businessIdInput.readOnly = false;
}

function showSalespersonModal() {
  const modal = document.getElementById("salespersonModal");
  const businessIdInput = document.getElementById("businessId");
  if (!modal || !businessIdInput) return;

  modal.classList.remove("hidden");
  modal.classList.add("flex");
  modal.setAttribute("aria-hidden", "false");
  document.body.style.overflow = "hidden";
  requestAnimationFrame(() => businessIdInput.focus());
}

function closeSalespersonModal() {
  const modal = document.getElementById("salespersonModal");
  if (!modal) return;

  modal.classList.add("hidden");
  modal.classList.remove("flex");
  modal.setAttribute("aria-hidden", "true");
  document.body.style.overflow = "";
  setCreateModeDefaults();

  if (state.lastTriggerButton) {
    state.lastTriggerButton.focus();
  }
}

function openCreateSalespersonModal(triggerButton = null) {
  state.lastTriggerButton =
    triggerButton || document.getElementById("openCreateSalespersonButton");
  setCreateModeDefaults();
  showSalespersonModal();
}

async function openEditSalespersonModal(employeeId, triggerButton = null) {
  const employee = state.employeeMap.get(employeeId) || (await getEmployeeById(employeeId));
  if (!employee) {
    console.error("找不到業務資料：", employeeId);
    return;
  }

  state.lastTriggerButton = triggerButton;
  state.salespersonFormMode = "edit";
  state.editingSalespersonId = employeeId;

  const modalTitle = document.getElementById("salespersonModalTitle");
  const submitButton = document.getElementById("salespersonSubmitButton");
  const businessIdInput = document.getElementById("businessId");
  const businessNameInput = document.getElementById("businessName");
  const birthdayInput = document.getElementById("birthday");
  const idNumberInput = document.getElementById("idNumber");
  const mobilePhoneInput = document.getElementById("mobilePhone");
  const emailInput = document.getElementById("email");
  const remarksInput = document.getElementById("remarks");

  if (
    !modalTitle ||
    !submitButton ||
    !businessIdInput ||
    !businessNameInput ||
    !birthdayInput ||
    !idNumberInput ||
    !mobilePhoneInput ||
    !emailInput ||
    !remarksInput
  ) {
    return;
  }

  modalTitle.textContent = "編輯業務人員";
  submitButton.textContent = "儲存修改";

  businessIdInput.value = employee.employeeCode || employee.employeeId;
  businessIdInput.readOnly = true;
  businessNameInput.value = employee.name || "";
  birthdayInput.value = normalizeDateForInput(employee.birthDate);
  idNumberInput.value = "";
  mobilePhoneInput.value = employee.phone || "";
  emailInput.value = employee.email || "";
  remarksInput.value = employee.note || "";

  showSalespersonModal();
}

function bindEvents() {
  const openCreateSalespersonButton = document.getElementById(
    "openCreateSalespersonButton",
  );
  const modal = document.getElementById("salespersonModal");
  const form = document.getElementById("salespersonForm");

  if (!openCreateSalespersonButton || !modal || !form) {
    return;
  }

  const closeButtons = modal.querySelectorAll("[data-close-salesperson-modal]");
  openCreateSalespersonButton.addEventListener("click", () => {
    openCreateSalespersonModal(openCreateSalespersonButton);
  });

  closeButtons.forEach((button) => {
    button.addEventListener("click", closeSalespersonModal);
  });

  modal.addEventListener("click", (event) => {
    if (event.target === modal) {
      closeSalespersonModal();
    }
  });

  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape" && !modal.classList.contains("hidden")) {
      closeSalespersonModal();
    }
  });

  form.addEventListener("submit", (event) => {
    event.preventDefault();
    if (!form.reportValidity()) {
      return;
    }

    const formData = Object.fromEntries(new FormData(form).entries());
    if (state.salespersonFormMode === "create") {
      console.log("新增業務人員：", formData);
    } else {
      console.log("編輯業務人員：", state.editingSalespersonId, formData);
    }
    closeSalespersonModal();
  });

  const tableBody = document.getElementById("salespersonTableBody");
  if (tableBody) {
    tableBody.addEventListener("click", async (event) => {
      const button = event.target.closest("button[data-action]");
      if (!button) return;

      const employeeId = button.dataset.employeeId || "";
      if (!employeeId) return;

      if (button.dataset.action === "view-customers") {
        window.location.href = buildCustomersPageUrl(employeeId);
        return;
      }

      if (button.dataset.action === "edit-salesperson") {
        await openEditSalespersonModal(employeeId, button);
      }
    });
  }
}

async function applyQueryMode() {
  const params = new URLSearchParams(window.location.search);
  const mode = params.get("mode");
  const salespersonId = params.get("id");
  if (mode !== "edit" || !salespersonId) {
    return;
  }

  const editButton = document.querySelector(
    `[data-action="edit-salesperson"][data-employee-id="${salespersonId}"]`,
  );
  await openEditSalespersonModal(
    salespersonId,
    editButton || document.getElementById("openCreateSalespersonButton"),
  );
}

async function initializeSalesCenterPage() {
  await validateSalesDataIntegrity();

  const [employees, summary] = await Promise.all([
    getEmployees(),
    getSalesCenterSummary(),
  ]);
  const rowViewModels = await buildEmployeeRowViewModels(employees);

  state.employees = employees;
  state.employeeMap = new Map(employees.map((item) => [item.employeeId, item]));
  state.rowViewModels = rowViewModels;

  updateSalesCenterKpis(summary);
  renderSalespersonRows();
}

document.addEventListener("DOMContentLoaded", async () => {
  try {
    await initializeSalesCenterPage();
    bindEvents();
    await applyQueryMode();
  } catch (error) {
    console.error("業務中心資料載入失敗：", error);
  }
});
