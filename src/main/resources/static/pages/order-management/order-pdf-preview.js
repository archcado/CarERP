document.addEventListener('DOMContentLoaded', function () {

    // ==========================================
    // 讀取網址參數，拿到這次要顯示的 orderId
    // ==========================================
    const urlParams = new URLSearchParams(window.location.search);
    const orderId = urlParams.get('orderId');

    if (!orderId) {
        alert('缺少訂單編號，無法顯示合約內容！');
        window.location.href = './order-management.html';
        return;
    }

    // 付款方式代碼 → 中文顯示（跟 order-management.js 的 openViewModal 用同一套對照表）
    const paymentMap = {
        CASH: '現金匯款',
        LOAN: '銀行貸款',
        CREDIT: "信用卡付款"
    };

    // ==========================================
    // 呼叫後端 API，取得這筆訂單的完整明細
    // ==========================================
    fetch(`/api/orders/${orderId}`)
        .then(response => {
            if (!response.ok) throw new Error('無法取得訂單明細');
            return response.json();
        })
        .then(data => {
            // 基本資訊
            document.getElementById('pdfOrderId').textContent = data.orderId;
            document.getElementById('pdfEmployeeName').textContent = data.employeeName;
            document.getElementById('pdfLicensePlate').textContent = data.licensePlate;
            document.getElementById('pdfPaymentMethod').textContent = paymentMap[data.paymentMethod] || data.paymentMethod;
            document.getElementById('pdfDeliveryDate').textContent = data.deliveryDate;

            // 客戶資料
            document.getElementById('pdfCustomerName').textContent = data.customerName;
            document.getElementById('pdfCustomerPhone').textContent = data.customerPhone;
            document.getElementById('pdfCustomerEmail').textContent = data.customerEmail;
            document.getElementById('pdfCustomerNationalId').textContent = data.customerNationalId;

            // 車輛詳細狀態
            document.getElementById('pdfVin').textContent = data.vin;
            document.getElementById('pdfMileage').textContent = (data.mileage || 0).toLocaleString() + ' KM';
            document.getElementById('pdfManufactureYear').textContent = data.manufactureYear;

            // 車輛金額明細
            document.getElementById('pdfVehicleDescription').textContent = `${data.brand} ${data.modelName}`;
            document.getElementById('pdfItemPrice').textContent = (data.totalAmount || 0).toLocaleString();
            document.getElementById('pdfTotalAmount').textContent = '總計 NT$ ' + (data.totalAmount || 0).toLocaleString();
        })
        .catch(error => {
            console.error('讀取合約資料發生錯誤:', error);
            alert('無法讀取合約資料，請稍後再試！');
        });

    // ==========================================
    // 自動填入民國年月日（從 order-management.js 搬過來的邏輯，這頁自己也要有）
    // ==========================================
    const today = new Date();
    const year = today.getFullYear() - 1911;
    const month = today.getMonth() + 1;
    const day = today.getDate();

    const yearElem = document.getElementById('contractYear');
    if (yearElem) {
        yearElem.textContent = year;
        document.getElementById('contractMonth').textContent = String(month).padStart(2, '0');
        document.getElementById('contractDay').textContent = String(day).padStart(2, '0');
    }
});