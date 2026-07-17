//假資料
const orderData = {
    'ORD001': { date: '2026/05/30', name: '王小姐', phone: '0912-111-222', sales: '王大明', status: '待處理', email: 'daming.wang@example.com', payment: 'cash', plate: 'TST-0001', vehicleTitle: 'Porsche', color: '白色',year:'2020', vehicleModel: 'Taycan 4S', fuel: '汽油', CC: '1798 ', price: '600,000', mileage: '8,000', deposit: '60,000', delivery: '2026-07-01', notes: '' },
    'ORD002': { date: '2026/05/25', name: '李大媽', phone: '0912-345-678', sales: '王大明', status: '已成交', email: 'dama.lee@example.com', payment: 'cash', plate: 'ABC-1234', vehicleTitle: 'Mercedes-Benz', color: '黑色',year:'2020', vehicleModel: 'S 580', fuel: '柴油', CC: '1798 ', price: '850,000', mileage: '24,500', deposit: '50,000', delivery: '2026-06-01', notes: '客戶要求加裝隔熱紙（型號 3M-V50）以及全車大美容，領牌當天需陪同確認證件。' },
    'ORD003': { date: '2026/05/20', name: '孫先生', phone: '0921-333-444', sales: '李佳玲', status: '已成交', email: 'sun@example.com', payment: 'loan', plate: 'SUN-5678', vehicleTitle: 'BMW', color: '深藍',year:'2022', vehicleModel: 'X5 xDrive40i', fuel: '油電', CC: '1798 ', price: '650,000', mileage: '7,500', deposit: '65,000', delivery: '2026-05-20', notes: '' },
    'ORD004': { date: '2026/05/18', name: '張先生', phone: '0930-555-666', sales: '王大明', status: '已取消', email: 'chang@example.com', payment: 'lease', plate: 'AUD-9999', vehicleTitle: 'Audi', color: '銀色',year:'2023', vehicleModel: 'Q7 55 TFSI', fuel: '電動車', CC: '1798 ', price: '800,000', mileage: '500', deposit: '80,000', delivery: '2026-05-18', notes: '' }
};

//伊婷自己整理的js文件

//查看、編輯、刪除的事件綁定
//幫文件加入一個監聽事件，等 DOM 載入完成這件事發生後，就執行裡面的程式碼
document.addEventListener("DOMContentLoaded", function () {

    //先綁定每一個data-modal-open，按下新增、編輯、查看按鈕的觸發事件
    let ModalOpen = document.querySelectorAll("[data-modal-open]");

    ModalOpen.forEach(function (btn) {
        btn.addEventListener("click", function () {
            openmodal(btn);
        });
    });

    //點擊新增、編輯、查看按鈕後的邏輯處理
    function openmodal(btn) {
        let openid = btn.getAttribute("data-modal-open");
        let result = document.getElementById(openid);

        if (!result) return; // 安全檢查

        result.classList.remove("hidden");
        result.classList.add("flex");

        // 如果是查看、編輯或刪除 Modal，帶入資料
        if (openid === "editOrderModal") {
            openEditModal(btn);
        } else if (openid === "deleteOrderModal") {
            let orderId = btn.getAttribute("data-order-id");
            document.getElementById("deleteModalRecordId").textContent = orderId.replace("ORD", "ORD-");
        } else if (openid === "viewOrderModal") {
            openViewModal(btn);
        }
    };

    //點擊查看按鈕後帶入資料
    function openViewModal(btn) {
        let vieworderid = btn.getAttribute("data-order-id");
        let paymentMap = {
            cash: '現金匯款',
            loan: '銀行貸款',
            lease: '企業租賃'
        };

        if (vieworderid) {
            let orderId = orderData[vieworderid]

            // 帶入查看訂單編號標題
            document.getElementById("viewOrderSubtitle").textContent
                = "訂單編號：" + vieworderid.replace("ORD", "ORD-")
            document.getElementById("viewOrderDate").textContent
                = "建立日期：" + orderId.date;

            // 帶入訂單資訊
            document.getElementById("viewOrderCustomerName").textContent = orderId.name;
            document.getElementById("viewOrderCustomerPhone").textContent = orderId.phone;
            document.getElementById("viewOrderCustomerEmail").textContent = orderId.email;
            document.getElementById("viewOrderCustomerSales").textContent = orderId.sales;
            document.getElementById("viewOrderCustomerStatus").textContent = orderId.status;

            // 帶入車輛資訊
            document.getElementById("viewOrderVehiclePlate").textContent = orderId.plate;
            document.getElementById("viewOrderVehicleModel").textContent = orderId.vehicleModel;
            document.getElementById("viewOrderVehicleColor").textContent = orderId.color;
            document.getElementById("viewOrderVehicleYear").textContent = orderId.year;
            document.getElementById("viewOrderVehicleMileage").textContent = orderId.mileage + "KM";
            document.getElementById("viewOrderVehicleCC").textContent = orderId.CC + "CC";

            // 帶入成交資訊
            document.getElementById("viewOrderPrice").textContent = orderId.price;
            document.getElementById("viewOrderDeposit").textContent = orderId.deposit;
            document.getElementById("viewOrderPayment").textContent = paymentMap[orderId.payment] || orderId.payment;
            document.getElementById("viewOrderDeliveryDate").textContent = orderId.delivery;
            document.getElementById("viewOrderNotes").textContent = orderId.notes;

        } else {

        }

    };

    //點擊編輯按鈕後帶入資料
    function openEditModal(btn) {
        let editorderid = btn.getAttribute("data-order-id");

        if (editorderid) {
            let orderId = orderData[editorderid]

            // 帶入編輯訂單編號標題
            document.getElementById("editOrderSubtitle").textContent
                = "訂單編號：" + editorderid.replace("ORD", "ORD-")
            document.getElementById("editOrderDate").textContent
                = "建立日期：" + orderId.date;

            // 帶入客戶卡片
            document.getElementById("editCustomerInput").value = orderId.name;
            document.getElementById("editCustomerName").textContent = orderId.name;
            document.getElementById("editCustomerPhone").textContent = "聯絡電話：" + orderId.phone;
            document.getElementById("editCustomerEmail").textContent = "電子郵件：" + orderId.email;
            document.getElementById("editCustomerSales").textContent = "業務人員：" + orderId.sales;

            // 帶入車輛卡片
            document.getElementById("editPlateInput").value = orderId.plate;
            document.getElementById("editVehicleTitle").textContent = orderId.vehicleTitle;
            document.getElementById("editVehicleColor").textContent = "車色：" + orderId.vehicleColor;
            document.getElementById("editVehicleModel").textContent = "年份 / 型號：" + orderId.vehicleModel;

            // 帶入成交資訊
            document.getElementById("editPrice").value = orderId.price;
            document.getElementById("editDeposit").value = orderId.deposit;
            document.getElementById("editPayment").value = orderId.payment;
            document.getElementById("editDeliveryDate").value = orderId.delivery;
            document.getElementById("editNotes").value = orderId.notes;

        } else {

        }
    };


    //先綁定每一個data-modal-close， 按下X或取消按鈕的觸發事件
    let Modalclose = document.querySelectorAll("[data-modal-close]");

    Modalclose.forEach(function (btn) {
        btn.addEventListener("click", function () {
            closemodal(btn);
        })
    });

    //點擊X、取消邏輯處理
    function closemodal(btn) {
        let closeid = btn.getAttribute("data-modal-close")
        let result = document.getElementById(closeid)

        result.classList.remove("flex");
        result.classList.add("hidden");

    };
    //新增、編輯modal，一鍵帶入預覽資訊
    let customerCard = document.getElementById("orderModalCustomerCard");
    let vehicleCard = document.getElementById("orderModalVehicleCard");

    // 客戶預設狀態
    // customerCard.innerHTML = `
    //   <div class="text-center text-on-surface-variant py-4">
    //     <span class="material-symbols-outlined">person_search</span>
    //     <p>請輸入客戶姓名後點擊一鍵帶入</p>
    //   </div>
    // `;
    // 車子預設狀態
    // vehicleCard.innerHTML = `
    // <div class="text-center text-on-surface-variant py-4">
    //     <span class="material-symbols-outlined">car_tag</span>
    //     <p>請輸入車牌號碼後點擊一鍵帶入</p>
    //   </div>
    // `
});

//列印的事件綁定

// 頁面載入時自動填入日期
document.addEventListener('DOMContentLoaded', function () {
    const today = new Date();

    const year = today.getFullYear() - 1911;  // 西元轉民國
    const month = today.getMonth() + 1;       // 月份從 0 開始所以要 +1
    const day = today.getDate();

    document.getElementById('contractYear').textContent = year;
    document.getElementById('contractMonth').textContent = String(month).padStart(2, '0'); //固定兩位數，前面+0
    document.getElementById('contractDay').textContent = String(day).padStart(2, '0');
});

// ==========================================
// 新增訂單 Modal：一鍵帶入邏輯 (全域函數)
// ==========================================

window.orderModalFillCustomer = function () {
    const inputValue = document.getElementById("orderModalCustomerInput").value;

    if (!inputValue) {
        alert("請先輸入客戶姓名！");
        return;
    }

    // ✨隱藏空狀態，顯示資料狀態
    document.getElementById("customerEmptyState").classList.add("hidden");
    document.getElementById("customerDataState").classList.remove("hidden");

    let fakeCustomerData = {
        name: "測試客戶",
        phone: "0900000000",
        email: "test@example.com",
        sales: "王大明"
    };

    // 填入資料
    document.getElementById("addOrderCustomerName").textContent = fakeCustomerData.name;
    document.getElementById("addOrderCustomerPhone").textContent = "聯絡電話：" + fakeCustomerData.phone;
    document.getElementById("addOrderCustomerEmail").textContent = "電子郵件：" + fakeCustomerData.email;
    document.getElementById("addOrderSales").textContent = "業務：" + fakeCustomerData.sales;
};

window.orderModalFillVehicle = function () {
    const inputValue = document.getElementById("orderModalPlateInput").value;

    if (!inputValue) {
        alert("請先輸入車籍資料！");
        return;
    }

    // ✨ 隱藏空狀態，顯示資料狀態
    document.getElementById("vehicleEmptyState").classList.add("hidden");
    document.getElementById("vehicleDataState").classList.remove("hidden");

    let fakeVehicleData = {
        title: "Toyota",
        plate: inputValue,
        model: "Altis"
    };

    document.getElementById("addOrderVehicleTitle").textContent = fakeVehicleData.title;
    document.getElementById("addOrderVehicleVin").textContent = "車牌：" + fakeVehicleData.plate;
    document.getElementById("addOrderVehicleModel").textContent = "型號：" + fakeVehicleData.model;
};