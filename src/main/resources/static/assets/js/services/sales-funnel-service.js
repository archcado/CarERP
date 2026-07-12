/**
 * 銷售漏斗統計計算服務
 * 職責：純計算邏輯，無副作用，不操作 DOM，不修改外部 state
 */

// ========== 常數定義 ==========

export const SALES_STAGE_CODES = Object.freeze({
  ASSIGNED_CUSTOMER: "assignedCustomer",
  REQUIREMENT_CONFIRMED: "requirementConfirmed",
  STORE_EXPERIENCE: "storeExperienceCompleted",
  QUOTATION_SENT: "quotationSent",
  CONTRACT_SIGNED: "contractSigned",
  DEAL_COMPLETED: "dealCompleted",
});

export const STAGE_LABELS = Object.freeze({
  assignedCustomer: "已分配客戶",
  requirementConfirmed: "需求已確認",
  storeExperienceCompleted: "已到店體驗",
  quotationSent: "報價已送出",
  contractSigned: "合約已簽署",
  dealCompleted: "交易已完成",
});

export const STAGE_ORDER = Object.freeze([
  "assignedCustomer",
  "requirementConfirmed",
  "storeExperienceCompleted",
  "quotationSent",
  "contractSigned",
  "dealCompleted",
]);

export const OPPORTUNITY_STATUS_CODES = Object.freeze({
  OPEN: "open",
  WON: "won",
  LOST: "lost",
  CANCELLED: "cancelled",
});

export const VALID_STAGE_CODES = new Set(Object.values(SALES_STAGE_CODES));
export const VALID_STATUS_CODES = new Set(Object.values(OPPORTUNITY_STATUS_CODES));
export const EXCLUDED_STATUSES = new Set(["cancelled"]);

// ========== 日期工具函式 ==========

function isDateInPeriod(dateStr, period) {
  if (!dateStr) return false;
  const date = new Date(dateStr);
  const startDate = new Date(period.startDate);
  const endDate = new Date(period.endDate);
  return date >= startDate && date <= endDate;
}

// ========== KPI 計算函式 ==========

/**
 * 計算在職業務人數
 */
export function calculateActiveSalespersonCount(salespersons) {
  return salespersons.filter(
    (salesperson) => salesperson.employmentStatus === "active",
  ).length;
}

// 暫時保留舊名稱，供尚未更新的頁面使用。
export const calculateActiveEmployeeCount = calculateActiveSalespersonCount;

/**
 * 計算統計期間成交數
 * @param {Array} opportunities - 商機列表
 * @param {Object} period - 統計期間 { startDate, endDate, label }
 */
export function calculateCompletedDealCount(opportunities, period) {
  return opportunities.filter((opp) => {
    if (opp.status !== "won") return false;
    if (!opp.completedAt) return false;
    return isDateInPeriod(opp.completedAt, period);
  }).length;
}

/**
 * 計算成交轉換率
 * cohort：期間建立且非已取消的有效商機
 * 分子：該 cohort 中在期間內成交的商機
 * @returns {number|null} 轉換率百分比（0-100），或 null 若 cohort 為 0
 */
export function calculateCohortConversionRate(opportunities, period) {
  // 篩選 cohort：createdAt 在期間內，status 不為 cancelled
  const cohort = opportunities.filter((opp) => {
    if (EXCLUDED_STATUSES.has(opp.status)) return false;
    return isDateInPeriod(opp.createdAt, period);
  });

  if (cohort.length === 0) {
    return null;
  }

  // 計算 cohort 中的成交數（必須是 cohort 的子集）
  const wonInCohort = cohort.filter((opp) => {
    if (opp.status !== "won") return false;
    if (!opp.completedAt) return false;
    return isDateInPeriod(opp.completedAt, period);
  }).length;

  const rate = (wonInCohort / cohort.length) * 100;
  return Math.round(rate * 10) / 10; // 一位小數
}

/**
 * 計算六階段累積到達數
 * 只統計 createdAt 位於期間內，且 status !== cancelled 的商機
 * 採用累積算法：若商機到達某階段，則該階段及之前所有階段計數 +1
 */
export function calculateStageCounts(opportunities, period) {
  // 篩選 cohort：期間建立、非已取消
  const cohort = opportunities.filter((opp) => {
    return (
      isDateInPeriod(opp.createdAt, period) &&
      opp.status !== "cancelled"
    );
  });

  // 初始化計數（Object 方式保留舊結構相容性）
  const counts = Object.fromEntries(
    STAGE_ORDER.map((stageCode) => [stageCode, 0]),
  );

  // 累積統計
  cohort.forEach((opportunity) => {
    // 決定該商機的最高到達階段
    let reachedStageCode = opportunity.stage;

    if (opportunity.status === "won") {
      reachedStageCode = "dealCompleted";
    }

    if (opportunity.status === "lost") {
      reachedStageCode =
        opportunity.lostStage || opportunity.stage;
    }

    // 找到到達階段的索引
    const reachedIndex = STAGE_ORDER.indexOf(reachedStageCode);

    if (reachedIndex < 0) {
      console.warn(
        "[sales-funnel-service] 無效的銷售階段",
        {
          opportunityId: opportunity.opportunityId,
          stage: reachedStageCode,
        },
      );
      return;
    }

    // 累積：該商機計入到達階段及之前的所有階段
    for (let index = 0; index <= reachedIndex; index += 1) {
      counts[STAGE_ORDER[index]] += 1;
    }
  });

  // 回傳 Object 格式以保留既有 viewState.stages 結構
  return counts;
}

/**
 * 計算流失最多階段
 * 只統計：status=lost，lostAt 在期間內，lostStage 為有效階段
 * 若多個階段並列，選擇階段序號最小（最靠前）的
 */
export function calculateLargestLostStage(opportunities, period) {
  const lostInPeriod = opportunities.filter((opp) => {
    if (opp.status !== "lost") return false;
    if (!opp.lostAt) return false;
    if (!opp.lostStage) return false;
    if (!VALID_STAGE_CODES.has(opp.lostStage)) return false;
    return isDateInPeriod(opp.lostAt, period);
  });

  if (lostInPeriod.length === 0) {
    return null;
  }

  // 按 lostStage 分組計數
  const stageLossCount = {};
  lostInPeriod.forEach((opp) => {
    if (!stageLossCount[opp.lostStage]) {
      stageLossCount[opp.lostStage] = 0;
    }
    stageLossCount[opp.lostStage]++;
  });

  // 找最大流失數，若並列則選更靠前的階段
  let largestStage = null;
  let maxCount = 0;

  Object.entries(stageLossCount).forEach(([stage, count]) => {
    if (count > maxCount) {
      largestStage = stage;
      maxCount = count;
    } else if (count === maxCount && largestStage) {
      // 並列時，選擇階段序號較小的（更靠前的銷售階段）
      const currentIndex = STAGE_ORDER.indexOf(stage);
      const largestIndex = STAGE_ORDER.indexOf(largestStage);
      if (currentIndex < largestIndex) {
        largestStage = stage;
      }
    }
  });

  return {
    code: largestStage,
    label: STAGE_LABELS[largestStage] || largestStage,
    lossCount: maxCount,
  };
}

/**
 * 計算員工已分配的客戶數
 * @param {string} salespersonId - 業務 ID
 * @param {Array} assignments - 客戶指派列表
 */
export function getAssignedCustomerCount(salespersonId, assignments) {
  const assignedCustomers = new Set();
  assignments
    .filter(
      (assignment) =>
        assignment.salespersonId === salespersonId &&
        assignment.isCurrent === true,
    )
    .forEach((a) => {
      assignedCustomers.add(a.customerId);
    });
  return assignedCustomers.size;
}

// ========== 摘要產生函式 ==========

/**
 * 產生全體漏斗摘要
 */
export function buildOverallFunnelSummary(opportunities, employees, period) {
  return {
    scope: "all",
    activeEmployeeCount: calculateActiveEmployeeCount(employees),
    completedDealCount: calculateCompletedDealCount(opportunities, period),
    overallConversionRate: calculateCohortConversionRate(opportunities, period),
    largestDropStage: calculateLargestLostStage(opportunities, period),
    stageCounts: calculateStageCounts(opportunities, period),
  };
}

/**
 * 產生個人漏斗摘要
 * @param {string} salespersonIdentifier - salespersonId；相容期間也接受 employeeId
 */
export function buildEmployeeFunnelSummary(
  salespersonIdentifier,
  opportunities,
  employees,
  period,
) {
  const salesperson = employees.find(
    (item) =>
      item.salespersonId === salespersonIdentifier ||
      item.employeeId === salespersonIdentifier,
  );
  const salespersonId = salesperson?.salespersonId || salespersonIdentifier;
  const salespersonOpportunities = opportunities.filter(
    (opportunity) =>
      opportunity.ownerSalespersonId === salespersonId,
  );

  return {
    scope: "employee",
    selectedSalespersonId: salespersonId,
    selectedEmployeeId: salesperson?.employeeId || salespersonIdentifier,
    selectedEmployeeName: salesperson
      ? salesperson.name
      : salespersonIdentifier,
    activeEmployeeCount: calculateActiveEmployeeCount(employees),
    completedDealCount: calculateCompletedDealCount(
      salespersonOpportunities,
      period,
    ),
    overallConversionRate: calculateCohortConversionRate(
      salespersonOpportunities,
      period,
    ),
    largestDropStage: calculateLargestLostStage(
      salespersonOpportunities,
      period,
    ),
    stageCounts: calculateStageCounts(salespersonOpportunities, period),
  };
}

/**
 * 產生員工漏斗表格行資料
 */
export function buildEmployeeFunnelRows(opportunities, employees, assignments, period) {
  return employees.map((employee) => {
    const salespersonOpportunities = opportunities.filter(
      (opportunity) =>
        opportunity.ownerSalespersonId === employee.salespersonId,
    );

    const assignedCustomerCount = getAssignedCustomerCount(
      employee.salespersonId,
      assignments,
    );

    const completedDealCount = calculateCompletedDealCount(
      salespersonOpportunities,
      period,
    );

    const conversionRate = calculateCohortConversionRate(
      salespersonOpportunities,
      period,
    );

    return {
      employeeId: employee.employeeId,
      salespersonId: employee.salespersonId,
      employeeCode: employee.employeeCode,
      employeeName: employee.name,
      employmentStatus: employee.employmentStatus,
      assignedCustomerCount,
      completedDealCount,
      conversionRate, // number or null，不含 % 符號
    };
  });
}
