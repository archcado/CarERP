// ============================================================
// 車輛共用資料來源
// 供「車輛管理」列表頁與「車輛詳細資料」頁共用，
// 未來要接後端 API 時，只需要替換這個檔案的資料來源即可。
// ============================================================

let vehicles = [
  {
    id: "V001",
    name: "Toyota Corolla Cross",
    year: 2024,
    brand: "Toyota",
    model: "Corolla Cross",
    plateNumber: "AAA-1001",
    displacement: "1,798 cc",
    color: "珍珠白",
    vin: "JTMAB3FV0N0010001",
    mileage: 8000,
    price: 798000,          // 建議售價
    purchasePrice: 700000,  // 收車價格
    status: "販售中",
    image: "https://lh3.googleusercontent.com/aida-public/AB6AXuDl04ndCc0v4u_OK8EUAOO1DqM0flhEGj_7hfRE6Ty0YDONNnYidnUUeoH-x7GLq5rA2ymW3kc9qj36whYHH9riiX_hC2RAY5t0VMP5d9_SYbE7Oh_ohRiuIPnGg0aRFxVwRf0JZOxrZN00fNEirvL1Pev1hyRs3mwPSWiKJdQORsne-WPGArsJqVfYFDFEZDps-5zvXuYZGftwxy5Gqz4MRTfKJ-TN03hKDoVJksIOrLrNvuavUskuDUPHYIwHVQRDzY6ZcKNvGxVY",
    maintenance: [
      { date: "2024-01-05", item: "外觀美容、內裝清潔", cost: 8000, status: "已完成", vendor: "永信汽車美容" },
      { date: "2024-01-08", item: "更換機油、機油芯", cost: 3000, status: "已完成", vendor: "台慶汽車保養廠" },
      { date: "2024-01-10", item: "煞車來令片檢查", cost: 2000, status: "待驗收", vendor: "精工汽車維修" }
    ]
  },

  {
    id: "V002",
    name: "Lexus NX200",
    year: 2021,
    brand: "Lexus",
    model: "NX200",
    plateNumber: "BBB-2002",
    displacement: "1,998 cc",
    color: "曜巖黑",
    vin: "JTHBJ1BZ0M2020002",
    mileage: 25000,
    price: 1380000,
    purchasePrice: 1250000,
    status: "販售中",
    image: "https://images.openai.com/static-rsc-4/lFAFZYF1pELrUcgU8VmLJcjb4lW3pmbcXReE9Z2X6tNE29Rv4cF605gmsPQBirREYh8VL0Zm4600NOAfd4Uz9-ICNQnQxZa3vgYBW__7z294B7E6R34l2S3UQkmN3HhcnZ3wGMmTtjswDyfQE0EkwSfA3kmzjfUhwD6ulNmBX1qJgE3cV860qwq4gA1Ocb46?purpose=fullsize",
    maintenance: [
      { date: "2023-09-01", item: "全車鍍膜美容", cost: 15000, status: "已完成", vendor: "皇家鍍膜工坊" },
      { date: "2023-09-05", item: "更換四輪輪胎", cost: 24000, status: "已完成", vendor: "台灣輪胎館" },
      { date: "2023-09-10", item: "底盤防鏽處理", cost: 6000, status: "進行中", vendor: "精工汽車維修" }
    ]
  },

  {
    id: "V003",
    name: "Audi A3 Sportback",
    year: 2019,
    brand: "Audi",
    model: "A3 Sportback",
    plateNumber: "CCC-3003",
    displacement: "1,395 cc",
    color: "冰川白",
    vin: "WAUZZZ8V0K1030003",
    mileage: 68000,
    price: 950000,
    purchasePrice: 850000,
    status: "販售中",
    image: "https://images.openai.com/static-rsc-4/1qbffKmFMelpRysLr2sfpt2v7KmlC9VD9osbRcZ1ioGuyGl-wX6RGqfMyia6cPbLOqUU3ijwurWONPT9mkiOou7c3l0WwfjRmYxpGXf35JApmZf9VB2qMF4_p_euXOeGY6xuGCLTrFOJr50YX7uMxOu1Wl6Olf9K750HiXbVmiBdIikDbvTEMI44MV4pZsQK?purpose=fullsize",
    maintenance: [
      { date: "2023-05-12", item: "更換正時皮帶組", cost: 18000, status: "已完成", vendor: "德系專修廠" },
      { date: "2023-05-15", item: "電瓶更換", cost: 4500, status: "已完成", vendor: "永信汽車美容" },
      { date: "2023-05-20", item: "車身鈑金噴漆", cost: 12000, status: "待驗收", vendor: "匠心鈑金" }
    ]
  },

  {
    id: "V004",
    name: "Mercedes-Benz C300",
    year: 2022,
    brand: "Mercedes-Benz",
    model: "C300",
    plateNumber: "DDD-4004",
    displacement: "1,991 cc",
    color: "曜巖黑",
    vin: "WDD2050451F400004",
    mileage: 32000,
    price: 1850000,
    purchasePrice: 1650000,
    status: "已成交",
    saleDate: "2023/10/12",
    image: "https://lh3.googleusercontent.com/aida-public/AB6AXuAR1JNaNb-oc-clJcnmg25dGhDLFHNvCS74wz57nL3y_ye7DfdN0HPpazrgo17cPA5vrJINGc4Qxa6sZv8fqrS8LRhg_SpSJXrFMWohC28QjEY3BQ8aB-aUtfEMfo8eu2RfZK1cwC7qt7SsTOy8YrbL9ZSwQdAXOiKzN5zjJS1cEBXzjJw5qvgpfenDT_K-fxMcEhx9dU_29SKwiRt1PohVfuWStsLpybtUGtbyrUAKkyLQ8z6Y8L3zSCDOF3mYK4C7lkmzGrhbVvTc",
    maintenance: [
      { date: "2023-10-22", item: "全車大美容、內裝清潔保養", cost: 12000, status: "已完成", vendor: "皇家鍍膜工坊" },
      { date: "2023-10-21", item: "更換原廠機油、機油芯", cost: 8000, status: "已完成", vendor: "台慶汽車保養廠" },
      { date: "2023-10-20", item: "前後來令片更換", cost: 5000, status: "待驗收", vendor: "精工汽車維修" }
    ]
  }
];
