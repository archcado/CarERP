/**
 * Node.js 診斷腳本 - 測試資料載入
 * 模擬瀏覽器中的 fetch 行為
 */

const fs = require("fs");
const path = require("path");

const DATA_DIR = path.join(__dirname, "智富車庫ERP_v3/assets/data/sales");

console.log("📋 [Diagnostic] 開始診斷資料載入\n");
console.log("=".repeat(60));

const tests = [
  {
    name: "employees.json",
    file: path.join(DATA_DIR, "employees.json"),
    rootKey: "employees",
  },
  {
    name: "customers.json",
    file: path.join(DATA_DIR, "customers.json"),
    rootKey: "customers",
  },
  {
    name: "customer-assignments.json",
    file: path.join(DATA_DIR, "customer-assignments.json"),
    rootKey: "customerAssignments",
  },
  {
    name: "sales-opportunities.json",
    file: path.join(DATA_DIR, "sales-opportunities.json"),
    rootKey: "salesOpportunities",
  },
  {
    name: "sales-activities.json",
    file: path.join(DATA_DIR, "sales-activities.json"),
    rootKey: "salesActivities",
  },
  {
    name: "sales-dictionaries.json",
    file: path.join(DATA_DIR, "sales-dictionaries.json"),
    rootKey: null,
  },
];

let allPassed = true;

for (const test of tests) {
  try {
    // 讀取 JSON 檔案
    const content = fs.readFileSync(test.file, "utf-8");
    const payload = JSON.parse(content);

    // 提取根節點
    let parsed;
    if (test.rootKey) {
      if (!(test.rootKey in payload)) {
        throw new Error(`Root key "${test.rootKey}" not found in payload`);
      }
      parsed = payload[test.rootKey];

      // 檢查是否為陣列
      if (!Array.isArray(parsed)) {
        throw new Error(
          `Expected array for root key "${test.rootKey}", got ${typeof parsed}`
        );
      }
    } else {
      parsed = payload;
      if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
        throw new Error(`Expected object for ${test.name}, got ${typeof parsed}`);
      }
    }

    // 成功
    console.log(`✅ ${test.name}`);
    if (Array.isArray(parsed)) {
      console.log(`   數據筆數: ${parsed.length}`);
      if (parsed.length > 0) {
        console.log(`   首筆欄位: ${Object.keys(parsed[0]).join(", ")}`);
      }
    } else {
      console.log(`   物件鍵: ${Object.keys(parsed).join(", ")}`);
    }
    console.log("");
  } catch (error) {
    console.error(`❌ ${test.name}`);
    console.error(`   錯誤: ${error.message}`);
    console.error("");
    allPassed = false;
  }
}

console.log("=".repeat(60));
if (allPassed) {
  console.log("✅ 所有資料檔案都能正確載入");
  process.exit(0);
} else {
  console.log("❌ 部分資料檔案載入失敗");
  process.exit(1);
}
