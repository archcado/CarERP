/**
 * 診斷銷售資料載入
 * 此腳本在瀏覽器主控台執行，用於逐一測試各資料函式
 */

(async function diagnose() {
  console.log(
    "%c[Sales Diagnostic] 開始診斷銷售資料載入",
    "color: cyan; font-weight: bold; font-size: 14px"
  );
  console.log("=".repeat(60));

  // 導入 Service 函式
  let diagnostics = [];

  try {
    const {
      getEmployees,
      getCustomers,
      getCustomerAssignments,
      getSalesOpportunities,
      getSalesActivities,
      getSalesDictionaries,
      validateSalesDataIntegrity,
    } = await import(
      "/智富車庫ERP_v3/assets/js/services/sales-data-service.js"
    );

    diagnostics = [
      ["employees", getEmployees],
      ["customers", getCustomers],
      ["customerAssignments", getCustomerAssignments],
      ["salesOpportunities", getSalesOpportunities],
      ["salesActivities", getSalesActivities],
      ["salesDictionaries", getSalesDictionaries],
    ];

    console.log(
      "%c[Sales Diagnostic] Service 導入成功",
      "color: green; font-weight: bold"
    );
    console.log("");

    // 逐一測試各函式
    console.log(
      "%c[Sales Diagnostic] 逐一測試資料函式",
      "color: blue; font-weight: bold; font-size: 12px"
    );

    for (const [name, loader] of diagnostics) {
      try {
        const result = await loader();
        console.log(
          `%c✅ ${name}`,
          "color: green; font-weight: bold; font-size: 11px"
        );
        console.log(`   資料筆數: ${Array.isArray(result) ? result.length : Object.keys(result).length}`);

        // 顯示前一筆資料的結構（除了 salesDictionaries）
        if (name !== "salesDictionaries" && Array.isArray(result) && result.length > 0) {
          console.log(`   首筆欄位: ${Object.keys(result[0]).join(", ")}`);
        }
      } catch (error) {
        console.error(
          `%c❌ ${name}`,
          "color: red; font-weight: bold; font-size: 11px"
        );
        console.error(`   錯誤: ${error.message}`);
        console.error(`   堆疊:`, error.stack);
      }
      console.log("");
    }

    // 測試 validateSalesDataIntegrity
    console.log(
      "%c[Sales Diagnostic] 測試資料整合驗證",
      "color: blue; font-weight: bold; font-size: 12px"
    );
    try {
      const validationResult = await validateSalesDataIntegrity();
      console.log("%c✅ validateSalesDataIntegrity 通過", "color: green; font-weight: bold");
      console.log(`   結果: ${JSON.stringify(validationResult).substring(0, 100)}...`);
    } catch (error) {
      console.error(
        "%c❌ validateSalesDataIntegrity 失敗",
        "color: red; font-weight: bold"
      );
      console.error(`   錯誤: ${error.message}`);
      console.error(`   堆疊:`, error.stack);
    }
  } catch (importError) {
    console.error(
      "%c[Sales Diagnostic] Service 導入失敗",
      "color: red; font-weight: bold; font-size: 14px"
    );
    console.error(`錯誤: ${importError.message}`);
    console.error(`堆疊:`, importError.stack);
  }

  console.log("");
  console.log("=".repeat(60));
  console.log(
    "%c[Sales Diagnostic] 診斷完成",
    "color: cyan; font-weight: bold; font-size: 14px"
  );
})();
