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
  return calculateCohortConversionMetrics(opportunities, period).rate;
}

/**
 * 回傳同期商機成交率的實際分子、分母與計算結果。
 */
export function calculateCohortConversionMetrics(opportunities, period) {
  // 篩選 cohort：createdAt 在期間內，status 不為 cancelled
  const cohort = opportunities.filter((opp) => {
    if (EXCLUDED_STATUSES.has(opp.status)) return false;
    return isDateInPeriod(opp.createdAt, period);
  });

  if (cohort.length === 0) {
    return {
      cohortCount: 0,
      cohortWonCount: 0,
      rate: null,
    };
  }

  // 計算 cohort 中的成交數（必須是 cohort 的子集）
  const wonInCohort = cohort.filter((opp) => {
    if (opp.status !== "won") return false;
    if (!opp.completedAt) return false;
    return isDateInPeriod(opp.completedAt, period);
  }).length;

  const rate = (wonInCohort / cohort.length) * 100;
  return {
    cohortCount: cohort.length,
    cohortWonCount: wonInCohort,
    rate: Math.round(rate * 10) / 10,
  };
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
 * 依六階段累積到達數，計算相鄰階段的落差與最大落差區間。
 * 落差代表尚未進入下一階段的商機數，不等同已流失商機數。
 */
export function calculateStageDropOffMetrics(stageCounts) {
  const allStageDropOffs = STAGE_ORDER.slice(0, -1).map(
    (fromStageCode, index) => {
      const toStageCode = STAGE_ORDER[index + 1];
      const fromCount = Number(stageCounts[fromStageCode]) || 0;
      const toCount = Number(stageCounts[toStageCode]) || 0;

      return {
        fromStageCode,
        toStageCode,
        fromLabel: STAGE_LABELS[fromStageCode] || fromStageCode,
        toLabel: STAGE_LABELS[toStageCode] || toStageCode,
        fromCount,
        toCount,
        dropCount: Math.max(0, fromCount - toCount),
      };
    },
  );
  const stageDropOffs = allStageDropOffs.filter(
    (item) => item.dropCount > 0,
  );
  const maxDropCount = stageDropOffs.reduce(
    (maximum, item) => Math.max(maximum, item.dropCount),
    0,
  );
  const topStageDropOffs = stageDropOffs.filter(
    (item) => item.dropCount === maxDropCount,
  );

  return {
    stageDropOffs,
    largestStageDropOff: topStageDropOffs[0] || null,
    topStageDropOffs,
  };
}

/**
 * 計算流失最多階段
 * 只統計：status=lost，lostAt 在期間內，lostStage 為有效階段
 * 若多個階段並列，選擇階段序號最小（最靠前）的
 */
export function calculateLargestLostStage(opportunities, period) {
  return calculateLostOpportunityMetrics(opportunities, period)
    .largestLostStage;
}

/**
 * 回傳統計期間流失商機總數與流失最多階段。
 */
export function calculateLostOpportunityMetrics(opportunities, period) {
  const lostInPeriod = opportunities.filter((opp) => {
    if (opp.status !== "lost") return false;
    if (!opp.lostAt) return false;
    if (!opp.lostStage) return false;
    if (!VALID_STAGE_CODES.has(opp.lostStage)) return false;
    return isDateInPeriod(opp.lostAt, period);
  });

  if (lostInPeriod.length === 0) {
    return {
      totalLostCount: 0,
      largestLostStage: null,
      lostStageCounts: [],
      topLostStages: [],
    };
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

  const lostStageCounts = STAGE_ORDER
    .filter((stage) => stageLossCount[stage] > 0)
    .map((stage) => ({
      code: stage,
      label: STAGE_LABELS[stage] || stage,
      lossCount: stageLossCount[stage],
    }));
  const topLostStages = lostStageCounts.filter(
    (stage) => stage.lossCount === maxCount,
  );

  return {
    totalLostCount: lostInPeriod.length,
    largestLostStage: {
      code: largestStage,
      label: STAGE_LABELS[largestStage] || largestStage,
      lossCount: maxCount,
    },
    lostStageCounts,
    topLostStages,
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

export function getAssignedCustomerCountInPeriod(
  salespersonId,
  assignments,
  period,
) {
  const startDate = new Date(period.startDate);
  const endDate = new Date(period.endDate);
  const assignedCustomers = new Set();

  assignments
    .filter((assignment) => {
      if (assignment.salespersonId !== salespersonId || !assignment.assignedAt) {
        return false;
      }
      const assignedAt = new Date(assignment.assignedAt);
      const unassignedAt = assignment.unassignedAt
        ? new Date(assignment.unassignedAt)
        : null;
      return assignedAt <= endDate && (!unassignedAt || unassignedAt >= startDate);
    })
    .forEach((assignment) => assignedCustomers.add(assignment.customerId));

  return assignedCustomers.size;
}

// ========== 摘要產生函式 ==========

/**
 * 產生全體漏斗摘要
 */
export function buildOverallFunnelSummary(opportunities, employees, period) {
  const conversionMetrics = calculateCohortConversionMetrics(
    opportunities,
    period,
  );
  const lostMetrics = calculateLostOpportunityMetrics(opportunities, period);
  const stageCounts = calculateStageCounts(opportunities, period);
  const dropOffMetrics = calculateStageDropOffMetrics(stageCounts);

  return {
    scope: "all",
    activeEmployeeCount: calculateActiveSalespersonCount(employees),
    completedDealCount: calculateCompletedDealCount(opportunities, period),
    overallConversionRate: conversionMetrics.rate,
    cohortCount: conversionMetrics.cohortCount,
    cohortWonCount: conversionMetrics.cohortWonCount,
    largestDropStage: lostMetrics.largestLostStage,
    totalLostCount: lostMetrics.totalLostCount,
    lostStageCounts: lostMetrics.lostStageCounts,
    topLostStages: lostMetrics.topLostStages,
    stageCounts,
    stageDropOffs: dropOffMetrics.stageDropOffs,
    largestStageDropOff: dropOffMetrics.largestStageDropOff,
    topStageDropOffs: dropOffMetrics.topStageDropOffs,
  };
}

/**
 * 產生個人漏斗摘要
 * @param {string} salespersonId - 業務 ID
 */
export function buildSalespersonFunnelSummary(
  salespersonId,
  opportunities,
  employees,
  period,
) {
  const salesperson = employees.find(
    (item) => item.salespersonId === salespersonId,
  );
  const salespersonOpportunities = opportunities.filter(
    (opportunity) =>
      opportunity.ownerSalespersonId === salespersonId,
  );
  const conversionMetrics = calculateCohortConversionMetrics(
    salespersonOpportunities,
    period,
  );
  const lostMetrics = calculateLostOpportunityMetrics(
    salespersonOpportunities,
    period,
  );
  const stageCounts = calculateStageCounts(salespersonOpportunities, period);
  const dropOffMetrics = calculateStageDropOffMetrics(stageCounts);

  return {
    scope: "salesperson",
    selectedSalespersonId: salespersonId,
    selectedSalespersonName: salesperson
      ? salesperson.name
      : salespersonId,
    activeEmployeeCount: calculateActiveSalespersonCount(employees),
    completedDealCount: calculateCompletedDealCount(
      salespersonOpportunities,
      period,
    ),
    overallConversionRate: conversionMetrics.rate,
    cohortCount: conversionMetrics.cohortCount,
    cohortWonCount: conversionMetrics.cohortWonCount,
    largestDropStage: lostMetrics.largestLostStage,
    totalLostCount: lostMetrics.totalLostCount,
    lostStageCounts: lostMetrics.lostStageCounts,
    topLostStages: lostMetrics.topLostStages,
    stageCounts,
    stageDropOffs: dropOffMetrics.stageDropOffs,
    largestStageDropOff: dropOffMetrics.largestStageDropOff,
    topStageDropOffs: dropOffMetrics.topStageDropOffs,
  };
}

/**
 * 產生員工漏斗表格行資料
 */
export function buildSalespersonFunnelRows(
  opportunities,
  employees,
  assignments,
  period,
) {
  return employees.map((employee) => {
    const salespersonOpportunities = opportunities.filter(
      (opportunity) =>
        opportunity.ownerSalespersonId === employee.salespersonId,
    );

    const assignedCustomerCount = getAssignedCustomerCountInPeriod(
      employee.salespersonId,
      assignments,
      period,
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
      salespersonId: employee.salespersonId,
      salespersonCode: employee.salespersonId,
      salespersonName: employee.name,
      employmentStatus: employee.employmentStatus,
      assignedCustomerCount,
      completedDealCount,
      conversionRate, // number or null，不含 % 符號
    };
  });
}
