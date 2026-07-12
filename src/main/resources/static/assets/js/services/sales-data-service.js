const DATA_BASE_URL = new URL("../../data/sales/", import.meta.url);

// 統計期間：所有銷售頁面使用一致的分析期間
const ANALYSIS_PERIOD = Object.freeze({
  startDate: new Date("2026-06-01T00:00:00+08:00"),
  endDate: new Date("2026-06-30T23:59:59+08:00"),
  label: "2026/06",
});

const DATASET_CONFIG = Object.freeze({
  employees: { file: "employees.json", rootKey: "employees" },
  customers: { file: "customers.json", rootKey: "customers" },
  salesOpportunities: {
    file: "sales-opportunities.json",
    rootKey: "salesOpportunities",
  },
  customerAssignments: {
    file: "customer-assignments.json",
    rootKey: "customerAssignments",
  },
  salesActivities: {
    file: "sales-activities.json",
    rootKey: "salesActivities",
  },
  customerFollowUps: {
    file: "customer-follow-ups.json",
    rootKey: "customerFollowUps",
  },
  salesDictionaries: {
    file: "sales-dictionaries.json",
    rootKey: null,
  },
});

const datasetCache = new Map();
const loadingPromiseCache = new Map();
let integrityValidationPromise = null;
const CUSTOMER_ASSIGNMENTS_WORKING_KEY =
  "zhifu-erp.sales.customer-assignments.v2";
const REQUIRED_SALES_STAGES = Object.freeze([
  { code: "assignedCustomer", label: "已分配客戶", order: 1 },
  { code: "requirementConfirmed", label: "需求已確認", order: 2 },
  { code: "storeExperienceCompleted", label: "已到店體驗", order: 3 },
  { code: "quotationSent", label: "報價已送出", order: 4 },
  { code: "contractSigned", label: "合約已簽署", order: 5 },
  { code: "dealCompleted", label: "交易已完成", order: 6 },
]);
const SALES_STAGE_ALIAS_MAP = Object.freeze({
  assignedCustomer: "assignedCustomer",
  requirementConfirmed: "requirementConfirmed",
  storeExperienceCompleted: "storeExperienceCompleted",
  quotationSent: "quotationSent",
  contractSigned: "contractSigned",
  dealCompleted: "dealCompleted",

  newCustomer: "assignedCustomer",
  vehicleViewing: "storeExperienceCompleted",
  testDrive: "storeExperienceCompleted",
  quotation: "quotationSent",
  contract: "contractSigned",
  dealClosed: "dealCompleted",
});

function deepClone(value) {
  if (typeof structuredClone === "function") {
    return structuredClone(value);
  }
  return JSON.parse(JSON.stringify(value));
}

function assertArray(value, datasetName) {
  if (!Array.isArray(value)) {
    throw new Error(`Invalid dataset shape: ${datasetName} must be an array.`);
  }
}

function parseDate(value, fieldName) {
  if (value === null || value === undefined || value === "") {
    return null;
  }
  const dateValue = new Date(value);
  if (Number.isNaN(dateValue.getTime())) {
    throw new Error(`Invalid date format at field "${fieldName}": ${value}`);
  }
  return dateValue;
}

function toMonthKey(dateValue) {
  const year = dateValue.getFullYear();
  const month = `${dateValue.getMonth() + 1}`.padStart(2, "0");
  return `${year}-${month}`;
}

function isCurrentMonth(dateValue, referenceDate = new Date()) {
  // Test data is currently concentrated in 2026-06; month-based summaries follow system date.
  return toMonthKey(dateValue) === toMonthKey(referenceDate);
}

function dedupeById(items, idField, datasetName) {
  const idSet = new Set();
  for (const item of items) {
    const id = item[idField];
    if (!id || typeof id !== "string") {
      throw new Error(
        `Invalid ID in ${datasetName}: field "${idField}" is required.`,
      );
    }
    if (idSet.has(id)) {
      throw new Error(`Duplicate ID in ${datasetName}: ${id}`);
    }
    idSet.add(id);
  }
}

function requireNumberOrNull(value, fieldName) {
  if (value === null) return;
  if (typeof value !== "number" || Number.isNaN(value)) {
    throw new Error(`Field "${fieldName}" must be a number or null.`);
  }
}

function getOpportunityDealAmount(opportunity) {
  return opportunity.quotedAmount ?? opportunity.expectedAmount ?? 0;
}

export function normalizeSalesStageCode(stageCode) {
  if (typeof stageCode !== "string" || stageCode.trim() === "") {
    return null;
  }
  const normalized = SALES_STAGE_ALIAS_MAP[stageCode];
  return normalized || null;
}

export function selectPrimaryOpportunity(opportunities) {
  if (!Array.isArray(opportunities) || opportunities.length === 0) {
    return null;
  }

  const toTimestamp = (value) => parseDate(value, "opportunity.date").getTime();

  const openOpportunities = opportunities
    .filter((item) => item.status === "open")
    .sort((a, b) => toTimestamp(b.createdAt) - toTimestamp(a.createdAt));

  if (openOpportunities.length > 0) {
    return openOpportunities[0];
  }

  return [...opportunities].sort((a, b) => {
    const timeA = a.closedAt ? toTimestamp(a.closedAt) : toTimestamp(a.createdAt);
    const timeB = b.closedAt ? toTimestamp(b.closedAt) : toTimestamp(b.createdAt);
    return timeB - timeA;
  })[0];
}

async function fetchJson(path) {
  const response = await fetch(path);

  if (!response.ok) {
    throw new Error(
      `Data load failed: ${response.status} ${response.statusText} (${path.toString()})`,
    );
  }

  return response.json();
}

export function clearSalesDataCache() {
  datasetCache.clear();
  loadingPromiseCache.clear();
  integrityValidationPromise = null;
}

function getLocalStorage() {
  try {
    if (typeof window !== "undefined" && window.localStorage) {
      return window.localStorage;
    }
    if (typeof localStorage !== "undefined") {
      return localStorage;
    }
  } catch (_error) {
    return null;
  }
  return null;
}

function normalizeWorkingAssignmentsPayload(payload) {
  if (Array.isArray(payload)) {
    return payload;
  }
  if (
    payload &&
    typeof payload === "object" &&
    Array.isArray(payload.customerAssignments)
  ) {
    return payload.customerAssignments;
  }
  throw new Error("Working assignment payload must be an array.");
}

function validateWorkingAssignments(
  assignments,
  salespersonIdSet,
  customerIdSet,
  assignmentSourceCodeSet,
) {
  assertArray(assignments, "customerAssignments(working)");
  dedupeById(assignments, "assignmentId", "customerAssignments(working)");

  const currentAssignmentCounter = new Map();
  for (const assignment of assignments) {
    if (!customerIdSet.has(assignment.customerId)) {
      throw new Error(
        `customerAssignments(working) invalid customerId: ${assignment.assignmentId}`,
      );
    }
    if (!salespersonIdSet.has(assignment.salespersonId)) {
      throw new Error(
        `customerAssignments(working) invalid salespersonId: ${assignment.assignmentId}`,
      );
    }
    if (!assignmentSourceCodeSet.has(assignment.assignmentSource)) {
      throw new Error(
        `customerAssignments(working) invalid assignmentSource: ${assignment.assignmentId}`,
      );
    }

    parseDate(
      assignment.assignedAt,
      `customerAssignments(working).assignedAt(${assignment.assignmentId})`,
    );
    parseDate(
      assignment.unassignedAt,
      `customerAssignments(working).unassignedAt(${assignment.assignmentId})`,
    );

    if (assignment.isCurrent) {
      if (assignment.unassignedAt !== null) {
        throw new Error(
          `customerAssignments(working) current assignment cannot have unassignedAt: ${assignment.assignmentId}`,
        );
      }
      const count = (currentAssignmentCounter.get(assignment.customerId) || 0) + 1;
      currentAssignmentCounter.set(assignment.customerId, count);
      if (count > 1) {
        throw new Error(
          `customerAssignments(working) duplicate current assignment for customerId: ${assignment.customerId}`,
        );
      }
    }
  }
}

async function loadCustomerAssignmentsWithWorkingCopy() {
  await ensureIntegrity();

  const baseAssignments = deepClone(await loadDataset("customerAssignments"));
  const storage = getLocalStorage();

  if (!storage) {
    return baseAssignments;
  }

  const rawPayload = storage.getItem(CUSTOMER_ASSIGNMENTS_WORKING_KEY);
  if (!rawPayload) {
    return baseAssignments;
  }

  try {
    const parsedPayload = JSON.parse(rawPayload);
    const workingAssignments = normalizeWorkingAssignmentsPayload(parsedPayload);
    const [employees, customers, dictionaries] = await Promise.all([
      loadDataset("employees"),
      loadDataset("customers"),
      loadDataset("salesDictionaries"),
    ]);

    validateWorkingAssignments(
      workingAssignments,
      new Set(employees.map((item) => item.salespersonId)),
      new Set(customers.map((item) => item.customerId)),
      new Set((dictionaries.assignmentSources || []).map((item) => item.code)),
    );

    return deepClone(workingAssignments);
  } catch (error) {
    console.warn(
      "[sales-data-service] Invalid assignment working copy, fallback to JSON base data.",
      error,
    );
    try {
      storage.removeItem(CUSTOMER_ASSIGNMENTS_WORKING_KEY);
    } catch (_removeError) {
      // Keep fallback behavior even if removing the corrupt key fails.
    }
    return baseAssignments;
  }
}

function createAssignmentId(existingAssignments) {
  const existingIdSet = new Set(existingAssignments.map((item) => item.assignmentId));

  for (let index = 0; index < 20; index += 1) {
    const candidate =
      typeof crypto !== "undefined" && typeof crypto.randomUUID === "function"
        ? crypto.randomUUID()
        : `ASN-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
    if (!existingIdSet.has(candidate)) {
      return candidate;
    }
  }

  throw new Error("Unable to generate unique assignmentId.");
}

function saveCustomerAssignmentWorkingCopy(assignments) {
  const storage = getLocalStorage();
  if (!storage) {
    throw new Error("localStorage is not available for assignment persistence.");
  }

  storage.setItem(
    CUSTOMER_ASSIGNMENTS_WORKING_KEY,
    JSON.stringify({
      version: 1,
      customerAssignments: assignments,
    }),
  );
}

async function loadDataset(datasetName) {
  if (datasetCache.has(datasetName)) {
    return datasetCache.get(datasetName);
  }

  if (loadingPromiseCache.has(datasetName)) {
    return loadingPromiseCache.get(datasetName);
  }

  const config = DATASET_CONFIG[datasetName];
  if (!config) {
    throw new Error(`Unknown dataset: ${datasetName}`);
  }

  const loadingPromise = (async () => {
    const fileUrl = new URL(config.file, DATA_BASE_URL);
    const payload = await fetchJson(fileUrl);
    const parsed = config.rootKey ? payload[config.rootKey] : payload;

    if (config.rootKey) {
      assertArray(parsed, datasetName);
    } else if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
      throw new Error(
        `Invalid dataset shape: ${datasetName} must be an object.`,
      );
    }

    datasetCache.set(datasetName, parsed);
    return parsed;
  })();

  loadingPromiseCache.set(datasetName, loadingPromise);

  try {
    return await loadingPromise;
  } finally {
    loadingPromiseCache.delete(datasetName);
  }
}

async function loadAllDatasets() {
  const [
    employees,
    customers,
    salesOpportunities,
    customerAssignments,
    salesActivities,
    customerFollowUps,
    salesDictionaries,
  ] = await Promise.all([
    loadDataset("employees"),
    loadDataset("customers"),
    loadDataset("salesOpportunities"),
    loadDataset("customerAssignments"),
    loadDataset("salesActivities"),
    loadDataset("customerFollowUps"),
    loadDataset("salesDictionaries"),
  ]);

  return {
    employees,
    customers,
    salesOpportunities,
    customerAssignments,
    salesActivities,
    customerFollowUps,
    salesDictionaries,
  };
}

export async function validateSalesDataIntegrity() {
  const {
    employees,
    customers,
    salesOpportunities,
    customerAssignments,
    salesActivities,
    customerFollowUps,
    salesDictionaries,
  } = await loadAllDatasets();

  dedupeById(employees, "employeeId", "employees");
  dedupeById(employees, "employeeCode", "employees");
  dedupeById(employees, "salespersonId", "employees");
  dedupeById(customers, "customerId", "customers");
  dedupeById(salesOpportunities, "opportunityId", "salesOpportunities");
  dedupeById(customerAssignments, "assignmentId", "customerAssignments");
  dedupeById(salesActivities, "activityId", "salesActivities");
  dedupeById(customerFollowUps, "followUpId", "customerFollowUps");

  const salespersonIdSet = new Set(
    employees.map((item) => item.salespersonId),
  );
  const customerIdSet = new Set(customers.map((item) => item.customerId));
  const opportunityIdSet = new Set(
    salesOpportunities.map((item) => item.opportunityId),
  );

  const stageCodeSet = new Set(
    (salesDictionaries.salesStages || [])
      .map((item) => normalizeSalesStageCode(item.code))
      .filter((item) => Boolean(item)),
  );
  const statusCodeSet = new Set(
    (salesDictionaries.opportunityStatuses || []).map((item) => item.code),
  );
  const activityTypeCodeSet = new Set(
    (salesDictionaries.activityTypes || []).map((item) => item.code),
  );
  const customerSourceCodeSet = new Set(
    (salesDictionaries.customerSources || []).map((item) => item.code),
  );
  const employmentStatusCodeSet = new Set(
    (salesDictionaries.employmentStatuses || []).map((item) => item.code),
  );
  const assignmentSourceCodeSet = new Set(
    (salesDictionaries.assignmentSources || []).map((item) => item.code),
  );
  const customerStatusCodeSet = new Set(
    (salesDictionaries.customerStatuses || []).map((item) => item.code),
  );
  const stageOrderSet = new Set();

  if ((salesDictionaries.salesStages || []).length !== REQUIRED_SALES_STAGES.length) {
    throw new Error("salesStages must contain exactly 6 active stages.");
  }

  for (const requiredStage of REQUIRED_SALES_STAGES) {
    if (!stageCodeSet.has(requiredStage.code)) {
      throw new Error(`salesStages missing required stage: ${requiredStage.code}`);
    }
  }

  for (const stage of salesDictionaries.salesStages || []) {
    const normalizedCode = normalizeSalesStageCode(stage.code);
    if (normalizedCode !== stage.code) {
      throw new Error(`salesStages contains deprecated stage code: ${stage.code}`);
    }
    const requiredStage = REQUIRED_SALES_STAGES.find(
      (item) => item.code === stage.code,
    );
    if (!requiredStage) {
      throw new Error(`salesStages contains unsupported stage code: ${stage.code}`);
    }
    if (stage.label !== requiredStage.label) {
      throw new Error(`salesStages label mismatch: ${stage.code} -> ${stage.label}`);
    }
    if (stage.order !== requiredStage.order) {
      throw new Error(`salesStages order mismatch: ${stage.code} -> ${stage.order}`);
    }
    if (stage.isActive === false) {
      throw new Error(`salesStages must be active: ${stage.code}`);
    }
    if (stageOrderSet.has(stage.order)) {
      throw new Error(`salesStages duplicate order: ${stage.order}`);
    }
    stageOrderSet.add(stage.order);
  }

  for (const requiredStage of REQUIRED_SALES_STAGES) {
    if (!stageOrderSet.has(requiredStage.order)) {
      throw new Error(`salesStages missing order: ${requiredStage.order}`);
    }
  }

  for (const employee of employees) {
    if (!employee.salespersonId || typeof employee.salespersonId !== "string") {
      throw new Error(
        `employees missing salespersonId: ${employee.employeeId}`,
      );
    }
    if (!employmentStatusCodeSet.has(employee.employmentStatus)) {
      throw new Error(
        `employees invalid employmentStatus: ${employee.employeeId} -> ${employee.employmentStatus}`,
      );
    }
    parseDate(employee.hireDate, `employees.hireDate(${employee.employeeId})`);
    parseDate(
      employee.birthDate,
      `employees.birthDate(${employee.employeeId})`,
    );
    parseDate(
      employee.terminatedAt,
      `employees.terminatedAt(${employee.employeeId})`,
    );
  }

  for (const customer of customers) {
    if (!customerSourceCodeSet.has(customer.customerSource)) {
      throw new Error(
        `customers invalid customerSource: ${customer.customerId} -> ${customer.customerSource}`,
      );
    }
    if (!customerStatusCodeSet.has(customer.customerStatus)) {
      throw new Error(
        `customers invalid customerStatus: ${customer.customerId} -> ${customer.customerStatus}`,
      );
    }
    requireNumberOrNull(
      customer.budgetMin,
      `customers.budgetMin(${customer.customerId})`,
    );
    requireNumberOrNull(
      customer.budgetMax,
      `customers.budgetMax(${customer.customerId})`,
    );
    parseDate(
      customer.createdAt,
      `customers.createdAt(${customer.customerId})`,
    );
  }

  for (const opportunity of salesOpportunities) {
    if (!customerIdSet.has(opportunity.customerId)) {
      throw new Error(
        `salesOpportunities invalid customerId: ${opportunity.opportunityId} -> ${opportunity.customerId}`,
      );
    }
    if (!salespersonIdSet.has(opportunity.ownerSalespersonId)) {
      throw new Error(
        `salesOpportunities invalid ownerSalespersonId: ${opportunity.opportunityId} -> ${opportunity.ownerSalespersonId}`,
      );
    }
    const normalizedStage = normalizeSalesStageCode(opportunity.stage);
    if (!normalizedStage || !stageCodeSet.has(normalizedStage)) {
      throw new Error(
        `salesOpportunities invalid stage: ${opportunity.opportunityId} -> ${opportunity.stage}`,
      );
    }
    if (!statusCodeSet.has(opportunity.status)) {
      throw new Error(
        `salesOpportunities invalid status: ${opportunity.opportunityId} -> ${opportunity.status}`,
      );
    }
    requireNumberOrNull(
      opportunity.expectedAmount,
      `salesOpportunities.expectedAmount(${opportunity.opportunityId})`,
    );
    requireNumberOrNull(
      opportunity.quotedAmount,
      `salesOpportunities.quotedAmount(${opportunity.opportunityId})`,
    );
    parseDate(
      opportunity.createdAt,
      `salesOpportunities.createdAt(${opportunity.opportunityId})`,
    );
    parseDate(
      opportunity.expectedCloseDate,
      `salesOpportunities.expectedCloseDate(${opportunity.opportunityId})`,
    );
    parseDate(
      opportunity.closedAt,
      `salesOpportunities.closedAt(${opportunity.opportunityId})`,
    );
    parseDate(
      opportunity.completedAt,
      `salesOpportunities.completedAt(${opportunity.opportunityId})`,
    );
    parseDate(
      opportunity.lostAt,
      `salesOpportunities.lostAt(${opportunity.opportunityId})`,
    );

    // 驗證 won 狀態
    if (opportunity.status === "won") {
      if (normalizedStage !== "dealCompleted") {
        throw new Error(
          `salesOpportunities won status must have stage=dealCompleted: ${opportunity.opportunityId}`,
        );
      }
      if (!opportunity.completedAt) {
        throw new Error(
          `salesOpportunities won status must have completedAt: ${opportunity.opportunityId}`,
        );
      }
      if (opportunity.lostAt || opportunity.lostStage) {
        throw new Error(
          `salesOpportunities won status must not have lostAt/lostStage: ${opportunity.opportunityId}`,
        );
      }
      // 驗證 completedAt >= createdAt
      const createdAt = new Date(opportunity.createdAt);
      const completedAt = new Date(opportunity.completedAt);
      if (completedAt < createdAt) {
        throw new Error(
          `salesOpportunities completedAt must be >= createdAt: ${opportunity.opportunityId}`,
        );
      }
      // closedAt 應等於 completedAt
      if (opportunity.closedAt && opportunity.closedAt !== opportunity.completedAt) {
        console.warn(
          `salesOpportunities closedAt differs from completedAt: ${opportunity.opportunityId}`,
        );
      }
    }

    // 驗證 lost 狀態
    if (opportunity.status === "lost") {
      if (!opportunity.lostAt) {
        throw new Error(
          `salesOpportunities lost status must have lostAt: ${opportunity.opportunityId}`,
        );
      }
      if (!opportunity.lostStage) {
        throw new Error(
          `salesOpportunities lost status must have lostStage: ${opportunity.opportunityId}`,
        );
      }
      if (opportunity.completedAt) {
        throw new Error(
          `salesOpportunities lost status must not have completedAt: ${opportunity.opportunityId}`,
        );
      }
      // 驗證 lostStage 是有效階段
      if (!stageCodeSet.has(opportunity.lostStage)) {
        throw new Error(
          `salesOpportunities invalid lostStage: ${opportunity.opportunityId} -> ${opportunity.lostStage}`,
        );
      }
      // 驗證 lostAt >= createdAt
      const createdAt = new Date(opportunity.createdAt);
      const lostAt = new Date(opportunity.lostAt);
      if (lostAt < createdAt) {
        throw new Error(
          `salesOpportunities lostAt must be >= createdAt: ${opportunity.opportunityId}`,
        );
      }
    }

    // 驗證 open 狀態
    if (opportunity.status === "open") {
      if (opportunity.completedAt || opportunity.lostAt || opportunity.lostStage) {
        throw new Error(
          `salesOpportunities open status must not have completedAt/lostAt/lostStage: ${opportunity.opportunityId}`,
        );
      }
    }

    if (opportunity.status === "won" && opportunity.closedAt === null) {
      throw new Error(
        `salesOpportunities won status must have closedAt: ${opportunity.opportunityId}`,
      );
    }
    if (opportunity.status === "lost" && opportunity.closedAt === null) {
      throw new Error(
        `salesOpportunities lost status must have closedAt: ${opportunity.opportunityId}`,
      );
    }
    if (normalizedStage === "dealCompleted" && opportunity.status !== "won") {
      throw new Error(
        `salesOpportunities dealCompleted stage must be won: ${opportunity.opportunityId}`,
      );
    }
  }

  const currentAssignmentCounter = new Map();
  for (const assignment of customerAssignments) {
    if (!customerIdSet.has(assignment.customerId)) {
      throw new Error(
        `customerAssignments invalid customerId: ${assignment.assignmentId} -> ${assignment.customerId}`,
      );
    }
    if (!salespersonIdSet.has(assignment.salespersonId)) {
      throw new Error(
        `customerAssignments invalid salespersonId: ${assignment.assignmentId} -> ${assignment.salespersonId}`,
      );
    }
    if (!assignmentSourceCodeSet.has(assignment.assignmentSource)) {
      throw new Error(
        `customerAssignments invalid assignmentSource: ${assignment.assignmentId}`,
      );
    }
    parseDate(
      assignment.assignedAt,
      `customerAssignments.assignedAt(${assignment.assignmentId})`,
    );
    parseDate(
      assignment.unassignedAt,
      `customerAssignments.unassignedAt(${assignment.assignmentId})`,
    );

    if (assignment.isCurrent) {
      const count =
        (currentAssignmentCounter.get(assignment.customerId) || 0) + 1;
      currentAssignmentCounter.set(assignment.customerId, count);
      if (count > 1) {
        throw new Error(
          `customerAssignments duplicate current assignment for customerId: ${assignment.customerId}`,
        );
      }
      if (assignment.unassignedAt !== null) {
        throw new Error(
          `customerAssignments current assignment cannot have unassignedAt: ${assignment.assignmentId}`,
        );
      }
    }
  }

  for (const activity of salesActivities) {
    if (!customerIdSet.has(activity.customerId)) {
      throw new Error(
        `salesActivities invalid customerId: ${activity.activityId} -> ${activity.customerId}`,
      );
    }
    if (!salespersonIdSet.has(activity.salespersonId)) {
      throw new Error(
        `salesActivities invalid salespersonId: ${activity.activityId} -> ${activity.salespersonId}`,
      );
    }
    if (
      activity.opportunityId !== null &&
      !opportunityIdSet.has(activity.opportunityId)
    ) {
      throw new Error(
        `salesActivities invalid opportunityId: ${activity.activityId} -> ${activity.opportunityId}`,
      );
    }
    if (!activityTypeCodeSet.has(activity.activityType)) {
      throw new Error(
        `salesActivities invalid activityType: ${activity.activityId} -> ${activity.activityType}`,
      );
    }
    parseDate(
      activity.activityAt,
      `salesActivities.activityAt(${activity.activityId})`,
    );
    parseDate(
      activity.nextFollowUpAt,
      `salesActivities.nextFollowUpAt(${activity.activityId})`,
    );
  }

  for (const followUp of customerFollowUps) {
    if (!customerIdSet.has(followUp.customerId)) {
      throw new Error(
        `customerFollowUps invalid customerId: ${followUp.followUpId} -> ${followUp.customerId}`,
      );
    }
    if (!salespersonIdSet.has(followUp.salespersonId)) {
      throw new Error(
        `customerFollowUps invalid salespersonId: ${followUp.followUpId} -> ${followUp.salespersonId}`,
      );
    }
    if (
      followUp.opportunityId !== null &&
      !opportunityIdSet.has(followUp.opportunityId)
    ) {
      throw new Error(
        `customerFollowUps invalid opportunityId: ${followUp.followUpId} -> ${followUp.opportunityId}`,
      );
    }
    if (!activityTypeCodeSet.has(followUp.followUpType)) {
      throw new Error(
        `customerFollowUps invalid followUpType: ${followUp.followUpId} -> ${followUp.followUpType}`,
      );
    }
    parseDate(
      followUp.scheduledAt,
      `customerFollowUps.scheduledAt(${followUp.followUpId})`,
    );
    parseDate(
      followUp.completedAt,
      `customerFollowUps.completedAt(${followUp.followUpId})`,
    );
    parseDate(
      followUp.cancelledAt,
      `customerFollowUps.cancelledAt(${followUp.followUpId})`,
    );
  }

  return {
    isValid: true,
    checkedAt: new Date().toISOString(),
  };
}

async function ensureIntegrity() {
  if (!integrityValidationPromise) {
    integrityValidationPromise = validateSalesDataIntegrity().catch((error) => {
      integrityValidationPromise = null;
      throw error;
    });
  }
  return integrityValidationPromise;
}

function sortByDateAsc(items, key) {
  return [...items].sort((a, b) => {
    const dateA = parseDate(a[key], `${key}(sortA)`);
    const dateB = parseDate(b[key], `${key}(sortB)`);
    return dateA - dateB;
  });
}

function getLatestActivityByCustomer(activities) {
  const latestMap = new Map();

  for (const activity of activities) {
    const current = latestMap.get(activity.customerId);
    if (!current) {
      latestMap.set(activity.customerId, activity);
      continue;
    }
    const currentDate = parseDate(current.activityAt, "activityAt(current)");
    const nextDate = parseDate(activity.activityAt, "activityAt(next)");
    if (nextDate > currentDate) {
      latestMap.set(activity.customerId, activity);
    }
  }

  return latestMap;
}

async function getSalespersonIdentityMaps() {
  const employees = await loadDataset("employees");
  return {
    employeeIdBySalespersonId: new Map(
      employees.map((item) => [item.salespersonId, item.employeeId]),
    ),
  };
}

async function addAssignmentCompatibilityAliases(assignments) {
  const { employeeIdBySalespersonId } = await getSalespersonIdentityMaps();
  return assignments.map((item) => ({
    ...item,
    // 暫時提供給尚未完成契約更新的頁面；正式關聯欄位為 salespersonId。
    employeeId: employeeIdBySalespersonId.get(item.salespersonId) || null,
  }));
}

async function addOpportunityCompatibilityAliases(opportunities) {
  const { employeeIdBySalespersonId } = await getSalespersonIdentityMaps();
  return opportunities.map((item) => ({
    ...item,
    ownerEmployeeId:
      employeeIdBySalespersonId.get(item.ownerSalespersonId) || null,
  }));
}

async function addActivityCompatibilityAliases(activities) {
  const { employeeIdBySalespersonId } = await getSalespersonIdentityMaps();
  return activities.map((item) => ({
    ...item,
    employeeId: employeeIdBySalespersonId.get(item.salespersonId) || null,
  }));
}

export async function getEmployees() {
  await ensureIntegrity();
  return deepClone(await loadDataset("employees"));
}

export async function getSalespersons() {
  return getEmployees();
}

export async function getCustomers() {
  await ensureIntegrity();
  return deepClone(await loadDataset("customers"));
}

export async function getSalesOpportunities() {
  await ensureIntegrity();
  const opportunities = await loadDataset("salesOpportunities");
  const normalized = opportunities.map((item) => ({
      ...item,
      stage: normalizeSalesStageCode(item.stage) || item.stage,
    }));
  return deepClone(await addOpportunityCompatibilityAliases(normalized));
}

export async function getCustomerAssignments() {
  const assignments = await loadCustomerAssignmentsWithWorkingCopy();
  return deepClone(await addAssignmentCompatibilityAliases(assignments));
}

export async function getSalesActivities() {
  await ensureIntegrity();
  const activities = await loadDataset("salesActivities");
  return deepClone(await addActivityCompatibilityAliases(activities));
}

export async function getCustomerFollowUps() {
  await ensureIntegrity();
  return deepClone(await loadDataset("customerFollowUps"));
}

export async function getSalesDictionaries() {
  await ensureIntegrity();
  const dictionaries = deepClone(await loadDataset("salesDictionaries"));
  dictionaries.salesStages = (dictionaries.salesStages || [])
    .map((item) => ({
      ...item,
      code: normalizeSalesStageCode(item.code) || item.code,
    }))
    .sort((a, b) => a.order - b.order);
  return dictionaries;
}

export async function getSalesStages() {
  const dictionaries = await getSalesDictionaries();
  return [...(dictionaries.salesStages || [])]
    .filter((item) => item.isActive !== false)
    .sort((a, b) => a.order - b.order);
}

export async function getSalesStageByCode(stageCode) {
  const normalizedStageCode = normalizeSalesStageCode(stageCode);
  if (!normalizedStageCode) return null;
  const stages = await getSalesStages();
  return stages.find((item) => item.code === normalizedStageCode) || null;
}

export async function getSalesStageLabel(stageCode) {
  const stage = await getSalesStageByCode(stageCode);
  return stage ? stage.label : null;
}

export async function getOpportunitiesByStage(stageCode) {
  const normalizedStageCode = normalizeSalesStageCode(stageCode);
  if (!normalizedStageCode) {
    return [];
  }
  const opportunities = await getSalesOpportunities();
  return opportunities.filter((item) => item.stage === normalizedStageCode);
}

export async function getEmployeeById(employeeId) {
  const employees = await getEmployees();
  return employees.find((item) => item.employeeId === employeeId) || null;
}

export async function getSalespersonById(salespersonId) {
  const salespersons = await getSalespersons();
  return (
    salespersons.find((item) => item.salespersonId === salespersonId) || null
  );
}

export async function getCustomerById(customerId) {
  const customers = await getCustomers();
  return customers.find((item) => item.customerId === customerId) || null;
}

export async function getOpportunityById(opportunityId) {
  const opportunities = await getSalesOpportunities();
  return (
    opportunities.find((item) => item.opportunityId === opportunityId) || null
  );
}

export async function getCurrentAssignmentByCustomerId(customerId) {
  const assignments = await getCustomerAssignments();
  const currentList = assignments.filter(
    (item) => item.customerId === customerId && item.isCurrent,
  );
  if (currentList.length > 1) {
    throw new Error(
      `Multiple current assignments detected for customerId: ${customerId}`,
    );
  }
  return currentList[0] || null;
}

export async function getCustomersByEmployeeId(employeeId) {
  const employee = await getEmployeeById(employeeId);
  if (!employee) return [];
  return getCustomersBySalespersonId(employee.salespersonId);
}

export async function getCustomersBySalespersonId(salespersonId) {
  const [customers, assignments] = await Promise.all([
    getCustomers(),
    getCustomerAssignments(),
  ]);
  const customerIdSet = new Set(
    assignments
      .filter(
        (item) =>
          item.salespersonId === salespersonId && item.isCurrent,
      )
      .map((item) => item.customerId),
  );
  return customers.filter((item) => customerIdSet.has(item.customerId));
}

export async function getOpportunitiesByEmployeeId(employeeId) {
  const employee = await getEmployeeById(employeeId);
  if (!employee) return [];
  return getOpportunitiesBySalespersonId(employee.salespersonId);
}

export async function getOpportunitiesBySalespersonId(salespersonId) {
  const opportunities = await getSalesOpportunities();
  return opportunities.filter(
    (item) => item.ownerSalespersonId === salespersonId,
  );
}

export async function getActivitiesByCustomerId(customerId) {
  const activities = await getSalesActivities();
  return sortByDateAsc(
    activities.filter((item) => item.customerId === customerId),
    "activityAt",
  );
}

export async function getUnassignedCustomers() {
  const [customers, assignments] = await Promise.all([
    getCustomers(),
    getCustomerAssignments(),
  ]);

  const assignedCustomerIds = new Set(
    assignments.filter((item) => item.isCurrent).map((item) => item.customerId),
  );

  return customers.filter(
    (customer) => !assignedCustomerIds.has(customer.customerId),
  );
}

export async function assignCustomerToSalesperson({
  customerId,
  salespersonId,
  assignmentSource = "manager",
  note = "",
}) {
  await ensureIntegrity();

  if (!customerId || typeof customerId !== "string") {
    throw new Error("assignCustomerToSalesperson requires a valid customerId.");
  }
  if (!salespersonId || typeof salespersonId !== "string") {
    throw new Error(
      "assignCustomerToSalesperson requires a valid salespersonId.",
    );
  }

  const [employees, customers, dictionaries] = await Promise.all([
    getEmployees(),
    getCustomers(),
    getSalesDictionaries(),
  ]);

  const customer = customers.find((item) => item.customerId === customerId);
  if (!customer) {
    throw new Error(`Customer not found: ${customerId}`);
  }
  if (customer.customerStatus !== "active") {
    throw new Error(
      `Customer is not assignable because status is "${customer.customerStatus}": ${customerId}`,
    );
  }

  const salesperson = employees.find(
    (item) => item.salespersonId === salespersonId,
  );
  if (!salesperson) {
    throw new Error(`Salesperson not found: ${salespersonId}`);
  }
  if (salesperson.employmentStatus !== "active") {
    throw new Error(
      `Inactive salesperson cannot receive new assignments: ${salespersonId}`,
    );
  }
  if (salesperson.acceptingAssignments === false) {
    throw new Error(`Salesperson is not accepting assignments: ${salespersonId}`);
  }

  const validAssignmentSourceSet = new Set(
    (dictionaries.assignmentSources || []).map((item) => item.code),
  );
  if (!validAssignmentSourceSet.has(assignmentSource)) {
    throw new Error(`Invalid assignmentSource: ${assignmentSource}`);
  }

  const assignments = await loadCustomerAssignmentsWithWorkingCopy();
  const currentAssignment = assignments.find(
    (item) => item.customerId === customerId && item.isCurrent,
  );
  if (currentAssignment) {
    throw new Error(
      `Customer already has a current assignment: ${customerId} -> ${currentAssignment.salespersonId}`,
    );
  }

  const newAssignment = {
    assignmentId: createAssignmentId(assignments),
    customerId,
    salespersonId,
    assignedAt: new Date().toISOString(),
    unassignedAt: null,
    isCurrent: true,
    assignmentSource,
    note: String(note ?? ""),
  };

  assignments.push(newAssignment);
  saveCustomerAssignmentWorkingCopy(assignments);

  datasetCache.delete("customerAssignments");
  loadingPromiseCache.delete("customerAssignments");

  return deepClone(newAssignment);
}

export async function reassignCustomerToSalesperson({
  customerId,
  targetSalespersonId,
  assignmentSource = "manager",
  note = "",
}) {
  await ensureIntegrity();

  if (!customerId || typeof customerId !== "string") {
    throw new Error(
      "reassignCustomerToSalesperson requires a valid customerId.",
    );
  }
  if (!targetSalespersonId || typeof targetSalespersonId !== "string") {
    throw new Error(
      "reassignCustomerToSalesperson requires a valid targetSalespersonId.",
    );
  }

  const [employees, customers, dictionaries] = await Promise.all([
    getEmployees(),
    getCustomers(),
    getSalesDictionaries(),
  ]);

  const customer = customers.find((item) => item.customerId === customerId);
  if (!customer) {
    throw new Error(`Customer not found: ${customerId}`);
  }
  if (customer.customerStatus !== "active") {
    throw new Error(
      `Customer is not reassignable because status is "${customer.customerStatus}": ${customerId}`,
    );
  }

  const targetSalesperson = employees.find(
    (item) => item.salespersonId === targetSalespersonId,
  );
  if (!targetSalesperson) {
    throw new Error(`Salesperson not found: ${targetSalespersonId}`);
  }
  if (targetSalesperson.employmentStatus !== "active") {
    throw new Error(
      `Inactive salesperson cannot receive reassignment: ${targetSalespersonId}`,
    );
  }
  if (targetSalesperson.acceptingAssignments === false) {
    throw new Error(
      `Salesperson is not accepting assignments: ${targetSalespersonId}`,
    );
  }

  const validAssignmentSourceSet = new Set(
    (dictionaries.assignmentSources || []).map((item) => item.code),
  );
  if (!validAssignmentSourceSet.has(assignmentSource)) {
    throw new Error(`Invalid assignmentSource: ${assignmentSource}`);
  }

  const assignments = await loadCustomerAssignmentsWithWorkingCopy();
  const currentAssignment = assignments.find(
    (item) => item.customerId === customerId && item.isCurrent,
  );
  if (!currentAssignment) {
    throw new Error(
      `No current assignment found for customer ${customerId}; use assignCustomerToSalesperson instead.`,
    );
  }
  if (currentAssignment.salespersonId === targetSalespersonId) {
    throw new Error(
      `New assignee is the same as current assignee: ${customerId} -> ${targetSalespersonId}`,
    );
  }

  const now = new Date().toISOString();
  const closedPreviousAssignment = {
    ...currentAssignment,
    isCurrent: false,
    unassignedAt: now,
  };
  const newAssignment = {
    assignmentId: createAssignmentId(assignments),
    customerId,
    salespersonId: targetSalespersonId,
    assignedAt: now,
    unassignedAt: null,
    isCurrent: true,
    assignmentSource,
    note: String(note ?? ""),
  };

  const nextAssignments = assignments.map((item) =>
    item.assignmentId === currentAssignment.assignmentId
      ? closedPreviousAssignment
      : item,
  );
  nextAssignments.push(newAssignment);

  saveCustomerAssignmentWorkingCopy(nextAssignments);
  datasetCache.delete("customerAssignments");
  loadingPromiseCache.delete("customerAssignments");

  return {
    previousAssignment: deepClone(closedPreviousAssignment),
    newAssignment: deepClone(newAssignment),
  };
}

// 暫時相容尚未更新的頁面；下一階段頁面改用 salespersonId 後可移除。
export async function assignCustomerToEmployee({
  customerId,
  employeeId,
  assignmentSource = "manager",
  note = "",
}) {
  const employee = await getEmployeeById(employeeId);
  if (!employee) {
    throw new Error(`Employee not found: ${employeeId}`);
  }
  return assignCustomerToSalesperson({
    customerId,
    salespersonId: employee.salespersonId,
    assignmentSource,
    note,
  });
}

export async function reassignCustomerToEmployee({
  customerId,
  newEmployeeId,
  assignmentSource = "manager",
  note = "",
}) {
  const employee = await getEmployeeById(newEmployeeId);
  if (!employee) {
    throw new Error(`Employee not found: ${newEmployeeId}`);
  }
  return reassignCustomerToSalesperson({
    customerId,
    targetSalespersonId: employee.salespersonId,
    assignmentSource,
    note,
  });
}

export async function resetCustomerAssignmentDemoData() {
  const storage = getLocalStorage();
  let removedKey = null;
  if (storage) {
    storage.removeItem(CUSTOMER_ASSIGNMENTS_WORKING_KEY);
    removedKey = CUSTOMER_ASSIGNMENTS_WORKING_KEY;
  }

  datasetCache.delete("customerAssignments");
  loadingPromiseCache.delete("customerAssignments");

  return {
    success: true,
    removedKey,
  };
}

export async function getEmployeeSalesSummary(employeeId) {
  const employee = await getEmployeeById(employeeId);
  if (!employee) {
    throw new Error(`Employee not found: ${employeeId}`);
  }

  const [currentCustomers, ownOpportunities, allOpportunities, activities] =
    await Promise.all([
    getCustomersByEmployeeId(employeeId),
    getOpportunitiesByEmployeeId(employeeId),
    getSalesOpportunities(),
    getSalesActivities(),
    ]);
  const now = ANALYSIS_PERIOD.endDate;

  // 使用固定的分析期間而非系統日期
  const analysisPeriodEnd = ANALYSIS_PERIOD.endDate;
  const openOpportunities = ownOpportunities.filter(
    (item) => item.status === "open",
  );
  const wonThisMonth = ownOpportunities.filter((item) => {
    if (item.status !== "won" || item.closedAt === null) return false;
    return isCurrentMonth(
      parseDate(item.closedAt, "opportunity.closedAt"),
      analysisPeriodEnd,
    );
  });

  const monthlyWonAmount = wonThisMonth.reduce((sum, item) => {
    return sum + getOpportunityDealAmount(item);
  }, 0);

  const opportunitiesByCustomer = new Map();
  for (const opportunity of allOpportunities) {
    const list = opportunitiesByCustomer.get(opportunity.customerId) || [];
    list.push(opportunity);
    opportunitiesByCustomer.set(opportunity.customerId, list);
  }

  const ownOpportunitiesByCustomer = new Map();
  for (const opportunity of ownOpportunities) {
    const list = ownOpportunitiesByCustomer.get(opportunity.customerId) || [];
    list.push(opportunity);
    ownOpportunitiesByCustomer.set(opportunity.customerId, list);
  }

  const latestActivityByCustomer = getLatestActivityByCustomer(activities);
  const overdueCustomerIds = new Set();

  for (const customer of currentCustomers) {
    const customerId = customer.customerId;
    const ownCustomerOpportunities =
      ownOpportunitiesByCustomer.get(customerId) || [];
    const fallbackCustomerOpportunities =
      opportunitiesByCustomer.get(customerId) || [];
    const candidateOpportunities =
      ownCustomerOpportunities.length > 0
        ? ownCustomerOpportunities
        : fallbackCustomerOpportunities;
    const primaryOpportunity = selectPrimaryOpportunity(candidateOpportunities);

    if (!primaryOpportunity || primaryOpportunity.status !== "open") {
      continue;
    }

    const latestActivity = latestActivityByCustomer.get(customerId);
    if (!latestActivity || !latestActivity.nextFollowUpAt) {
      continue;
    }

    const nextFollowUpDate = parseDate(
      latestActivity.nextFollowUpAt,
      "activity.nextFollowUpAt",
    );

    if (nextFollowUpDate < now) {
      overdueCustomerIds.add(customerId);
    }
  }

  return {
    employeeId,
    salespersonId: employee.salespersonId,
    currentAssignedCustomerCount: currentCustomers.length,
    openOpportunityCount: openOpportunities.length,
    monthlyWonOpportunityCount: wonThisMonth.length,
    monthlyWonAmount,
    overdueFollowUpCustomerCount: overdueCustomerIds.size,
    monthlyCommissionAmount: null,
    commissionDataAvailable: false,
  };
}

export async function getSalespersonSalesSummary(salespersonId) {
  const salesperson = await getSalespersonById(salespersonId);
  if (!salesperson) {
    throw new Error(`Salesperson not found: ${salespersonId}`);
  }
  return getEmployeeSalesSummary(salesperson.employeeId);
}

export async function getSalesCenterSummary() {
  const [employees, opportunities] = await Promise.all([
    getEmployees(),
    getSalesOpportunities(),
  ]);

  // 使用固定的分析期間而非系統日期
  const analysisPeriodEnd = ANALYSIS_PERIOD.endDate;
  const totalEmployeeCount = employees.length;
  const activeEmployeeCount = employees.filter(
    (item) => item.employmentStatus === "active",
  ).length;

  const wonThisMonth = opportunities.filter((item) => {
    if (item.status !== "won" || item.closedAt === null) return false;
    return isCurrentMonth(
      parseDate(item.closedAt, "opportunity.closedAt"),
      analysisPeriodEnd,
    );
  });

  const monthlyWonAmount = wonThisMonth.reduce((sum, item) => {
    return sum + getOpportunityDealAmount(item);
  }, 0);

  return {
    totalEmployeeCount,
    activeEmployeeCount,
    monthlyWonVehicleCount: wonThisMonth.length,
    monthlyWonAmount,
    monthlyCommissionAmount: null,
    commissionDataAvailable: false,
  };
}

export async function getSalesFunnelSummary() {
  const [activeStages, opportunities] = await Promise.all([
    getSalesStages(),
    getSalesOpportunities(),
  ]);

  const includedOpportunities = opportunities.filter(
    (item) => item.status !== "cancelled",
  );

  const stageCountMap = {};
  for (const stage of activeStages) {
    stageCountMap[stage.code] = 0;
  }

  for (const item of includedOpportunities) {
    if (Object.prototype.hasOwnProperty.call(stageCountMap, item.stage)) {
      stageCountMap[item.stage] += 1;
    }
  }

  const stageCounts = activeStages.map((stage) => ({
    stageCode: stage.code,
    stageLabel: stage.label,
    stageOrder: stage.order,
    count: stageCountMap[stage.code] || 0,
  }));

  const adjacentConversionRates = [];
  for (let index = 0; index < stageCounts.length - 1; index += 1) {
    const fromStage = stageCounts[index];
    const toStage = stageCounts[index + 1];
    const conversionRate =
      fromStage.count > 0
        ? Number(((toStage.count / fromStage.count) * 100).toFixed(2))
        : null;

    adjacentConversionRates.push({
      fromStageCode: fromStage.stageCode,
      toStageCode: toStage.stageCode,
      fromCount: fromStage.count,
      toCount: toStage.count,
      conversionRate,
    });
  }

  const denominatorStageCode =
    activeStages.length > 0 ? activeStages[0].code : null;
  const denominatorCount = denominatorStageCode
    ? stageCountMap[denominatorStageCode]
    : 0;
  const wonCount = includedOpportunities.filter(
    (item) => item.status === "won",
  ).length;
  const dealCloseConversionRate =
    denominatorCount > 0
      ? Number(((wonCount / denominatorCount) * 100).toFixed(2))
      : null;

  let maxDropOffStage = null;
  let maxDropOffValue = Number.NEGATIVE_INFINITY;
  for (const conversion of adjacentConversionRates) {
    const dropValue = conversion.fromCount - conversion.toCount;
    if (dropValue > maxDropOffValue) {
      maxDropOffValue = dropValue;
      maxDropOffStage = {
        fromStageCode: conversion.fromStageCode,
        toStageCode: conversion.toStageCode,
        dropCount: dropValue,
      };
    }
  }

  return {
    denominatorStageCode,
    denominatorCount,
    wonCount,
    dealCloseConversionRate,
    stageCounts,
    adjacentConversionRates,
    maxDropOffStage,
  };
}

const SalesDataService = {
  getEmployees,
  getSalespersons,
  getCustomers,
  getSalesOpportunities,
  getCustomerAssignments,
  getSalesActivities,
  getCustomerFollowUps,
  getSalesDictionaries,
  getSalesStages,
  getSalesStageByCode,
  getSalesStageLabel,
  normalizeSalesStageCode,
  selectPrimaryOpportunity,
  getEmployeeById,
  getSalespersonById,
  getCustomerById,
  getOpportunityById,
  getCurrentAssignmentByCustomerId,
  getCustomersByEmployeeId,
  getCustomersBySalespersonId,
  getOpportunitiesByEmployeeId,
  getOpportunitiesBySalespersonId,
  getOpportunitiesByStage,
  getActivitiesByCustomerId,
  getUnassignedCustomers,
  getEmployeeSalesSummary,
  getSalespersonSalesSummary,
  getSalesCenterSummary,
  getSalesFunnelSummary,
  assignCustomerToEmployee,
  assignCustomerToSalesperson,
  reassignCustomerToEmployee,
  reassignCustomerToSalesperson,
  resetCustomerAssignmentDemoData,
  clearSalesDataCache,
  validateSalesDataIntegrity,
};

export default SalesDataService;
