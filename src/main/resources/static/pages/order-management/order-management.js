
let currentEditOrderId = null;
let currentEditCustomerId = null;
let currentEditVehicleId = null;
let currentDeleteOrderId = null;

//伊婷自己整理的js文件

//查看、編輯、刪除的事件綁定
//幫文件加入一個監聽事件，等 DOM 載入完成這件事發生後，就執行裡面的程式碼
document.addEventListener("DOMContentLoaded", function () {

    // 1. 網頁載入後，第一件事就是去呼叫後端拿資料
    fetchOrderList();

    // ==========================================
    // 定義 Fetch 拿取訂單列表的函數
    // ==========================================

    function fetchOrderList() {
        const tbody = document.getElementById('orderListBody');
        if (!tbody) return;

        fetch('/api/orders')
            .then(response => {
                if (!response.ok) throw new Error('網路連線失敗');
                return response.json();
            })
            .then(data => {
                tbody.innerHTML = ''; // 清空表格
                orderData = {}; // 清空全域變數

                data.forEach(order => {
                    orderData[order.orderId] = order;

                    let contractCell = '-';
                    if (order.orderStatus === 'COMPLETED') {
                        if (order.documentId) {
                            contractCell = `<a target="_blank" href="./order-pdf-preview.html?orderId=${order.orderId}" class="text-primary underline">合約</a>`;
                        } else {
                            contractCell = `<a target="_blank" href="./order-pdf-preview.html?orderId=${order.orderId}" class="text-warning underline">待簽署</a>`;
                        }
                    }

                    // 判斷狀態標籤顏色 (配合你的畫面看起來是英文的 COMPLETED，你可以針對這個去調整條件)
                    let statusBadge = '';
                    if (order.orderStatus === '待處理' || order.orderStatus === 'PENDING') statusBadge = '<span class="erp-badge is-warning">待處理</span>';
                    else if (order.orderStatus === '已成交' || order.orderStatus === 'COMPLETED') statusBadge = '<span class="erp-badge is-success">已成交</span>';
                    else if (order.orderStatus === '已取消' || order.orderStatus === 'CANCELLED') statusBadge = '<span class="erp-badge is-danger">已取消</span>';
                    else statusBadge = `<span class="erp-badge">${order.orderStatus}</span>`;

                    // ✨ 處理日期：如果有日期資料，就把 'T' 切掉只留前面；如果沒有就顯示 '-'
                    let formattedDate = order.createdAt ? order.createdAt.split('T')[0] : '-';

                    // 組合 HTML
                    const rowHtml = `
      <tr class="hover:bg-surface-container-low/50 transition-colors group">
        <td class="font-body-md text-body-md py-4 px-6 text-primary font-medium">${order.orderId}</td>
        
        <!-- ✨ 這裡換成了我們剛處理好的 formattedDate -->
        <td class="text-left font-body-md text-body-md py-4 px-6 text-on-surface-variant">${formattedDate}</td>
        
        <!-- ✨ 這裡換成了 employeeName -->
        <td class="font-body-md text-body-md py-4 px-6 text-primary">${order.employeeName || '-'}</td>
        
        <td class="font-body-md text-body-md py-4 px-6 text-on-surface-variant text-right">NT$ ${order.totalAmount || 0}</td>
        <td class="font-body-md text-body-md py-4 px-6 text-primary">${order.customerName}</td>
        <td class="font-body-md text-body-md py-4 px-6 text-primary tabular-nums">${order.licensePlate || '-'}</td>
        <td class="py-4 px-6 text-center erp-col-status">${statusBadge}</td>
        <td class="font-body-md text-body-md py-4 px-6 text-primary text-center">${contractCell}</td>
        <td class="py-4 px-6 text-right erp-col-action">
          <div class="erp-table-actions">
            <button class="erp-btn-sm is-secondary" data-modal-open="viewOrderModal" data-order-id="${order.orderId}">查看</button>
            <button class="erp-btn-sm is-secondary" data-modal-open="editOrderModal" data-order-id="${order.orderId}">編輯</button>
            <button class="erp-btn-sm is-primary" data-modal-open="deleteOrderModal" data-order-id="${order.orderId}">刪除</button>
          </div>
        </td>
      </tr>
    `;
                    tbody.insertAdjacentHTML('beforeend', rowHtml);
                });


                // ✨ 重點：資料長完、按鈕也生出來之後，我們才去綁定按鈕的點擊事件！
                bindModalEvents();
            })
            .catch(error => {
                console.error('抓取資料失敗:', error);
            });
    }

    // ==========================================
    // 綁定 Modal 按鈕事件的函數
    // ==========================================

    function bindModalEvents() {

        // =========================================
        // 1. 處理所有「開啟 Modal」的按鈕
        // =========================================
        let ModalOpen = document.querySelectorAll("[data-modal-open]");

        // 小技巧：用 cloneNode 複製一個自己並替換掉，這可以消除按鈕身上舊的監聽事件
        ModalOpen.forEach(function (btn) {
            btn.replaceWith(btn.cloneNode(true));
        });

        // 重新抓取洗乾淨的按鈕，並正式綁定點擊事件
        document.querySelectorAll("[data-modal-open]").forEach(function (btn) {
            btn.addEventListener("click", function () {
                openmodal(btn);
            });
        });

        // =========================================
        // 2. 處理所有「關閉 Modal」的按鈕 (右上角的 X 或是取消按鈕)
        // =========================================
        /*let Modalclose = document.querySelectorAll("[data-modal-close]");

        // 一樣先洗掉舊的事件
        Modalclose.forEach(function (btn) {
            btn.replaceWith(btn.cloneNode(true));
        });

        // 重新綁定關閉事件
        document.querySelectorAll("[data-modal-close]").forEach(function (btn) {
            btn.addEventListener("click", function () {
                closemodal(btn);
            });
        });*/
    }

    // 綁定開啟按鈕
    /*let ModalOpen = document.querySelectorAll("[data-modal-open]");
    ModalOpen.forEach(function (btn) {
        // 先移除可能重複綁定的事件，避免重複觸發
        btn.replaceWith(btn.cloneNode(true));
    });
    // 重新抓取乾淨的按鈕並綁定
    document.querySelectorAll("[data-modal-open]").forEach(function (btn) {
        btn.addEventListener("click", function () {
            openmodal(btn);
        });
    });

    // 綁定關閉按鈕
    let Modalclose = document.querySelectorAll("[data-modal-close]");
    Modalclose.forEach(function (btn) {
        btn.addEventListener("click", function () {
            closemodal(btn);
        });
    });*/

    // ==========================================
    // 新增訂單的儲存邏輯
    // ==========================================
    const btnSubmitAddOrder = document.getElementById("btnSubmitAddOrder");
    if (btnSubmitAddOrder) {
        btnSubmitAddOrder.addEventListener("click", function () {

            const requestBody = {
                customerName: document.getElementById("orderModalCustomerInput").value,
                customerPhone: document.getElementById("addOrderCustomerPhone").textContent.replace("聯絡電話：", ""),
                customerEmail: document.getElementById("addOrderCustomerEmail").textContent.replace("電子郵件：", ""),
                licensePlate: document.getElementById("orderModalPlateInput").value,
                totalAmount: parseFloat(document.getElementById("addOrderPrice").value.replace(/,/g, '') || 0),
                depositAmount: parseFloat(document.getElementById("addOrderDeposit").value.replace(/,/g, '') || 0),
                paymentMethod: document.getElementById("addOrderPayment").value,
                deliveryDate: document.getElementById("addOrderDeliveryDate").value,
                orderStatus: document.getElementById("addOrderStatus").value,
                note: document.getElementById("addOrderNotes").value
            };

            if (!requestBody.customerName || !requestBody.licensePlate) {
                alert("請確實填寫「客戶姓名」與「車牌號碼」！");
                return;
            }


            fetch('/api/orders', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(requestBody)
            })
                .then(response => {
                    if (!response.ok) throw new Error('新增失敗');
                    return response.json();
                })
                .then(savedOrder => {
                    alert(`🎉 訂單新增成功！編號為：${savedOrder.orderId}`);

                    // 關閉 Modal
                    let addModal = document.getElementById("addOrderModal");
                    if (addModal) {
                        addModal.classList.remove("flex");
                        addModal.classList.add("hidden");
                    }

                    // 重新整理列表
                    fetchOrderList();

                    // 清空表單
                    document.getElementById("orderModalCustomerInput").value = '';
                    document.getElementById("orderModalPlateInput").value = '';
                    document.getElementById("addOrderPrice").value = '';
                    document.getElementById("addOrderDeposit").value = '';
                    document.getElementById("addOrderNotes").value = '';
                    document.getElementById("customerDataState").classList.add("hidden");
                    document.getElementById("customerEmptyState").classList.remove("hidden");
                    document.getElementById("vehicleDataState").classList.add("hidden");
                    document.getElementById("vehicleEmptyState").classList.remove("hidden");
                })
                .catch(error => {
                    console.error('儲存時發生錯誤:', error);
                    alert('系統發生錯誤，無法新增訂單！');
                });
        });
    }
    const btnSubmitEditOrder = document.getElementById("btnSubmitEditOrder");
    if (btnSubmitEditOrder) {
        btnSubmitEditOrder.addEventListener("click", function () {

            const requestBody = {
                customerId: currentEditCustomerId,
                vehicleId: currentEditVehicleId,
                totalAmount: parseFloat(document.getElementById("editPrice").value.replace(/,/g, '') || 0),
                depositAmount: parseFloat(document.getElementById("editDeposit").value.replace(/,/g, '') || 0),
                paymentMethod: document.getElementById("editPayment").value,
                deliveryDate: document.getElementById("editDeliveryDate").value,
                orderStatus: document.getElementById("editStatus").value,
                note: document.getElementById("editNotes").value
            };

            fetch(`/api/orders/${currentEditOrderId}`, {
                method: 'PUT',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(requestBody)
            })
                .then(response => {
                    if (!response.ok) throw new Error('更新失敗');
                    return response.json();
                })
                .then(updatedOrder => {
                    alert(`✅ 訂單更新成功！`);
                    fetchOrderList(); // 重新整理列表
                })
                .catch(error => {
                    console.error('更新時發生錯誤:', error);
                    alert('系統發生錯誤，無法更新訂單！');
                });
        });
    }
    const btnConfirmDeleteOrder = document.getElementById("btnConfirmDeleteOrder");
    if (btnConfirmDeleteOrder) {
        btnConfirmDeleteOrder.addEventListener("click", function () {
            fetch(`/api/orders/${currentDeleteOrderId}`, {
                method: 'DELETE'
            })
                .then(response => {
                    if (!response.ok) throw new Error('刪除失敗');
                    alert('✅ 訂單已刪除！');
                    fetchOrderList(); // 重新整理列表
                })
                .catch(error => {
                    console.error('刪除時發生錯誤:', error);
                    alert('系統發生錯誤，無法刪除訂單！');
                });
        });
    }

    //第一版-假資料版
    //先綁定每一個data-modal-open，按下新增、編輯、查看按鈕的觸發事件
    /*let ModalOpen = document.querySelectorAll("[data-modal-open]");

    ModalOpen.forEach(function (btn) {
        btn.addEventListener("click", function () {
            openmodal(btn);
        });
    });*/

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
            currentDeleteOrderId = orderId;
            document.getElementById("deleteModalRecordId").textContent = orderId.replace("ORD", "ORD-");
        } else if (openid === "viewOrderModal") {
            openViewModal(btn);
        }
    };

    //點擊查看按鈕後帶入資料
    function openViewModal(btn) {
        let vieworderid = btn.getAttribute("data-order-id");
        let paymentMap = {
            CASH: '現金匯款',
            LOAN: '銀行貸款',
            CREDIT: "信用卡付款"
        };

        if (vieworderid) {
            // ✨ 發送 GET 請求，呼叫你的「取得單一訂單明細」API
            fetch(`/api/orders/${vieworderid}`)
                .then(response => {
                    if (!response.ok) throw new Error('無法取得訂單明細');
                    return response.json();
                })
                .then(detailData => {
                    // 這裡拿到的 detailData，就是完整的 OrderDetailDTO！

                    // 帶入查看訂單編號標題
                    document.getElementById("viewOrderSubtitle").textContent
                        = "訂單編號：" + vieworderid.replace("ORD", "ORD-");
                    document.getElementById("viewOrderDate").textContent
                        = "建立日期：" + detailData.createdAt;

                    // 帶入訂單資訊
                    document.getElementById("viewOrderCustomerName").textContent = detailData.customerName;
                    document.getElementById("viewOrderCustomerPhone").textContent = detailData.customerPhone;
                    document.getElementById("viewOrderCustomerEmail").textContent = detailData.customerEmail;
                    document.getElementById("viewOrderCustomerSales").textContent = detailData.employeeName;
                    document.getElementById("viewOrderCustomerStatus").textContent = detailData.orderStatus;

                    // 帶入車輛資訊
                    document.getElementById("viewOrderVehiclePlate").textContent = detailData.licensePlate;
                    document.getElementById("viewOrderVehicleModel").textContent = detailData.modelName;
                    document.getElementById("viewOrderVehicleColor").textContent = detailData.color;
                    document.getElementById("viewOrderVehicleYear").textContent = detailData.manufactureYear;

                    // 若欄位可能為 null，可加個判斷避免顯示 nullKM
                    document.getElementById("viewOrderVehicleMileage").textContent = (detailData.mileage || 0) + " KM";
                    document.getElementById("viewOrderVehicleCC").textContent = (detailData.displacement || 0) + " CC";

                    // 帶入成交資訊
                    document.getElementById("viewOrderPrice").textContent = detailData.totalAmount;
                    document.getElementById("viewOrderDeposit").textContent = detailData.depositAmount;
                    document.getElementById("viewOrderPayment").textContent = paymentMap[detailData.paymentMethod] || detailData.paymentMethod;
                    document.getElementById("viewOrderDeliveryDate").textContent = detailData.deliveryDate;

                    // 修正拼字：改成單數的 .note
                    document.getElementById("viewOrderNotes").textContent = detailData.note;
                })
                .catch(error => {
                    console.error('讀取明細發生錯誤:', error);
                    alert('無法讀取訂單明細資料！');
                });

        }

        /*原本測試寫的
        let orderId = orderData[vieworderid]

        // 帶入查看訂單編號標題
        document.getElementById("viewOrderSubtitle").textContent
            = "訂單編號：" + vieworderid.replace("ORD", "ORD-")
        document.getElementById("viewOrderDate").textContent
            = "建立日期：" + orderId.createdAt;

        // 帶入訂單資訊
        document.getElementById("viewOrderCustomerName").textContent = orderId.customerName;
        document.getElementById("viewOrderCustomerPhone").textContent = orderId.customerPhone;
        document.getElementById("viewOrderCustomerEmail").textContent = orderId.customerEmail;
        document.getElementById("viewOrderCustomerSales").textContent = orderId.employeeName;
        document.getElementById("viewOrderCustomerStatus").textContent = orderId.orderStatus;

        // 帶入車輛資訊
        document.getElementById("viewOrderVehiclePlate").textContent = orderId.licensePlate;
        document.getElementById("viewOrderVehicleModel").textContent = orderId.modelName;
        document.getElementById("viewOrderVehicleColor").textContent = orderId.color;
        document.getElementById("viewOrderVehicleYear").textContent = orderId.manufactureYear;
        document.getElementById("viewOrderVehicleMileage").textContent = orderId.mileage + "KM";
        document.getElementById("viewOrderVehicleCC").textContent = orderId.displacement + "CC";

        // 帶入成交資訊
        document.getElementById("viewOrderPrice").textContent = orderId.totalAmount;
        document.getElementById("viewOrderDeposit").textContent = orderId.depositAmount;
        document.getElementById("viewOrderPayment").textContent = paymentMap[orderId.paymentMethod] || orderId.paymentMethod;
        document.getElementById("viewOrderDeliveryDate").textContent = orderId.deliveryDate;
        document.getElementById("viewOrderNotes").textContent = orderId.note;

    } else {

    }*/

    };

    //點擊編輯按鈕後帶入資料
    function openEditModal(btn) {
        let editorderid = btn.getAttribute("data-order-id");
        currentEditOrderId = editorderid; // 記住現在編輯的是哪一筆


        if (editorderid) {
            fetch(`/api/orders/${editorderid}`)
                .then(response => {
                    if (!response.ok) throw new Error('無法取得訂單明細');
                    return response.json();
                })
                .then(detailData => {
                    document.getElementById("editOrderSubtitle").textContent
                        = "訂單編號：" + editorderid.replace("ORD", "ORD-");
                    document.getElementById("editOrderDate").textContent
                        = "建立日期：" + detailData.createdAt;

                    currentEditCustomerId = detailData.customerId;
                    currentEditVehicleId = detailData.vehicleId;


                    // 客戶卡片
                    document.getElementById("editCustomerInput").value = detailData.customerName;
                    document.getElementById("editCustomerName").textContent = detailData.customerName;
                    document.getElementById("editCustomerPhone").textContent = "聯絡電話：" + detailData.customerPhone;
                    document.getElementById("editCustomerEmail").textContent = "電子郵件：" + detailData.customerEmail;
                    document.getElementById("editCustomerSales").textContent = "業務人員：" + detailData.employeeName;

                    // 車輛卡片
                    document.getElementById("editPlateInput").value = detailData.licensePlate;
                    document.getElementById("editVehicleTitle").textContent = detailData.modelName;
                    document.getElementById("editVehicleColor").textContent = "車色：" + detailData.color;
                    document.getElementById("editVehicleModel").textContent = "年份 / 型號：" + detailData.manufactureYear + " / " + detailData.modelName;

                    // 成交資訊
                    document.getElementById("editPrice").value = detailData.totalAmount;
                    document.getElementById("editDeposit").value = detailData.depositAmount;
                    document.getElementById("editPayment").value = detailData.paymentMethod;
                    document.getElementById("editDeliveryDate").value = detailData.deliveryDate;
                    document.getElementById("editNotes").value = detailData.note;
                    document.getElementById("editStatus").value = detailData.orderStatus;
                })
                .catch(error => {
                    console.error('讀取編輯資料發生錯誤:', error);
                    alert('無法讀取訂單資料！');
                });
        }
    };
    //一開始的假資料
    /*function openEditModal(btn) {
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
    };*/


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
    /*let customerCard = document.getElementById("orderModalCustomerCard");
    let vehicleCard = document.getElementById("orderModalVehicleCard");*/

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

    let yearElem = document.getElementById('contractYear');
    if (yearElem) {  // 如果畫面上有這個元素，才塞資料進去
        yearElem.textContent = year;
        document.getElementById('contractMonth').textContent = String(month).padStart(2, '0');
        document.getElementById('contractDay').textContent = String(day).padStart(2, '0');
    }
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
    /*document.getElementById("customerEmptyState").classList.add("hidden");
    document.getElementById("customerDataState").classList.remove("hidden");

    let fakeCustomerData = {
        name: "測試客戶",
        phone: "0900000000",
        email: "test@example.com",
        sales: "王大明"
    };*/

    // ✨ 發送 GET 請求，呼叫後端的客戶查詢 API (路徑依據 Controller 修改)
    fetch(`/api/customers/search?name=${inputValue}`)
        .then(response => {
            if (!response.ok) throw new Error('找不到此客戶');
            return response.json();
        })
        .then(customerData => {
            // 隱藏空狀態，顯示資料狀態
            document.getElementById("customerEmptyState").classList.add("hidden");
            document.getElementById("customerDataState").classList.remove("hidden");

            // ✨ 將後端傳回的真實資料填入畫面，替換成 Customer DTO 裡的變數名稱
            document.getElementById("addOrderCustomerName").textContent = customerData.customerId;
            document.getElementById("addOrderCustomerPhone").textContent = "聯絡電話：" + customerData.phone;
            document.getElementById("addOrderCustomerEmail").textContent = "電子郵件：" + customerData.email;
            document.getElementById("addOrderSales").textContent = "業務：" + (customerData.salespersonName || '無');
        })
        .catch(error => {
            console.error('查詢客戶失敗:', error);
            alert("找不到該客戶資料，請確認姓名是否正確！");
        });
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