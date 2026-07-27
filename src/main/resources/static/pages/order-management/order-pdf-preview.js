document.addEventListener('DOMContentLoaded', function () {

    const urlParams = new URLSearchParams(window.location.search);
    const orderId = urlParams.get('orderId');

    if (!orderId) {
        showToast('缺少訂單編號，無法顯示合約內容！', 'error');
        window.location.href = './order-management.html';
        return;
    }

    const paymentMap = { CASH: '現金匯款', LOAN: '銀行貸款', CREDIT: '信用卡付款' };

    let currentDocumentId = null;
    let orderData = {};
    let saleSignUploaded = false;
    let customerSignUploaded = false;
    let isContractFullySaved = false;

    // ==========================================
    // 儲存完成後的 UI 狀態
    // ==========================================
    function setDocumentSaved() {
        const btn = document.getElementById('btnSaveContract');
        if (!btn) return;
        btn.innerHTML = '<span class="material-symbols-outlined text-[18px]">check_circle</span> 已儲存';
        btn.disabled = true;
        btn.classList.add('opacity-60');
        document.getElementById('saveWarning')?.classList.add('hidden');
    }

    // ==========================================
    // 合約簽署完成，鎖定整個頁面為唯讀
    // ==========================================
    function lockSignedContract() {
        isContractFullySaved = true;
        // 勾選並禁用兩項聲明核受框
        ['chk1', 'chk2'].forEach(function (id) {
            const chk = document.getElementById(id);
            if (chk) { chk.checked = true; chk.disabled = true; }
        });
        // 隱藏簽名上傳區（圖片由 loadSignatureImage 顯示）
        document.getElementById('saleSignUploadArea')?.classList.add('hidden');
        document.getElementById('customerSignUploadArea')?.classList.add('hidden');
        // 禁用上傳按鈕
        const btnSale = document.getElementById('btnUploadSaleSign');
        const btnCust = document.getElementById('btnUploadCustomerSign');
        if (btnSale) btnSale.disabled = true;
        if (btnCust) btnCust.disabled = true;
        // 鎖定儲存按鈕
        setDocumentSaved();
    }

    // ==========================================
    // 透明建立文件記錄（簽名上傳前自動呼叫）
    // ==========================================
    function ensureDocument() {
        if (currentDocumentId) return Promise.resolve(currentDocumentId);
        const currentUser = window.CurrentUser.getCurrentUser();
        if (!currentUser) return Promise.reject(new Error('未登入'));
        return fetch('/api/documents/sales', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                vehicleId: orderData.vehicleId,
                customerId: orderData.customerId,
                orderId: orderId,
                employeeId: currentUser.employeeId,
                docType: 'ONLINE_CONTRACT',
                filePath: 'ONLINE',
                note: ''
            })
        })
            .then(res => { if (!res.ok) throw new Error('建立合約失敗'); return res.json(); })
            .then(doc => { currentDocumentId = doc.documentId; return doc.documentId; });
    }

    // ==========================================
    // 載入訂單資料
    // ==========================================
    fetch(`/api/orders/${orderId}`)
        .then(response => {
            if (!response.ok) throw new Error('無法取得訂單明細');
            return response.json();
        })
        .then(data => {
            orderData = data;

            // orderId 優先使用 URL 參數（永遠正確），data.orderId 作為備用
            document.getElementById('pdfOrderId').textContent = orderId || data.orderId || '';
            document.getElementById('pdfEmployeeName').textContent = data.employeeName;
            document.getElementById('pdfLicensePlate').textContent = data.licensePlate;
            document.getElementById('pdfPaymentMethod').textContent = paymentMap[data.paymentMethod] || data.paymentMethod;
            document.getElementById('pdfDeliveryDate').textContent = data.deliveryDate;
            document.getElementById('pdfCustomerName').textContent = data.customerName;
            document.getElementById('pdfCustomerPhone').textContent = data.customerPhone;
            document.getElementById('pdfCustomerEmail').textContent = data.customerEmail;
            document.getElementById('pdfCustomerNationalId').textContent = data.customerNationalId;
            document.getElementById('pdfVin').textContent = data.vin;
            document.getElementById('pdfMileage').textContent = (data.mileage || 0).toLocaleString() + ' KM';
            document.getElementById('pdfManufactureYear').textContent = data.manufactureYear;
            document.getElementById('pdfVehicleDescription').textContent = `${data.brand} ${data.modelName}`;
            document.getElementById('pdfItemPrice').textContent = (data.totalAmount || 0).toLocaleString();
            document.getElementById('pdfTotalAmount').textContent = '總計 NT$ ' + (data.totalAmount || 0).toLocaleString();

            if (data.documentId) {
                if (data.saleSign && data.customerSign) {
                    // 兩個簽名均存在：完整簽署狀態，鎖定頁面
                    currentDocumentId = data.documentId;
                    lockSignedContract();
                    loadSignatureImage('sale', data.documentId);
                    loadSignatureImage('customer', data.documentId);
                } else {
                    // 合約尚未完整儲存（上次開啟未按「儲存合約」）：將舊資料删除，重新開始空白合約
                    const cleanupUser = window.CurrentUser?.getCurrentUser?.();
                    if (cleanupUser?.employeeId) {
                        fetch(`/api/documents/${encodeURIComponent(data.documentId)}?employeeId=${encodeURIComponent(cleanupUser.employeeId)}`, {
                            method: 'DELETE'
                        }).catch(() => {});
                    }
                    // currentDocumentId 保持 null，重新開始
                }
            }
        })
        .catch(error => {
            console.error('讀取合約資料發生錯誤:', error);
            showToast('無法讀取合約資料，請稍後再試！', 'error');
        });

    // 填入民國年月日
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

    // ==========================================
    // 儲存合約按鈕（驗證後才儲存）
    // ==========================================
    const btnSave = document.getElementById('btnSaveContract');
    const saveWarning = document.getElementById('saveWarning');

    if (btnSave) {
        btnSave.addEventListener('click', function () {
            const chk1 = document.getElementById('chk1');
            const chk2 = document.getElementById('chk2');
            const bothChecked = chk1?.checked && chk2?.checked;
            const bothSigned = saleSignUploaded && customerSignUploaded;

            if (!bothChecked || !bothSigned) {
                let msg = '';
                if (!bothChecked && !bothSigned) {
                    msg = '請勾選兩項聲明事項，並上傳雙方簽名後再儲存。';
                } else if (!bothChecked) {
                    msg = '已上傳簽名，但請勾選兩項聲明事項後再儲存。';
                } else {
                    msg = '已勾選聲明，但請上傳業務代表與客戶雙方簽名後再儲存。';
                }
                if (saveWarning) {
                    saveWarning.textContent = msg;
                    saveWarning.classList.remove('hidden');
                }
                return;
            }

            btnSave.disabled = true;
            btnSave.innerHTML = '<span class="material-symbols-outlined text-[18px]">hourglass_top</span> 儲存中...';

            ensureDocument()
                .then(() => lockSignedContract())
                .catch(err => {
                    console.error('儲存合約失敗:', err);
                    showToast('儲存失敗，請再試一次！', 'error');
                    btnSave.disabled = false;
                    btnSave.innerHTML = '<span class="material-symbols-outlined text-[18px]">save</span> 儲存合約';
                });
        });
    }

    // ==========================================
    // 簽名圖片載入（fetch + blob URL）
    // ==========================================
    function loadSignatureImage(type, docId) {
        const imgEl = document.getElementById(type === 'sale' ? 'saleSignImg' : 'customerSignImg');
        const btn = document.getElementById(type === 'sale' ? 'btnUploadSaleSign' : 'btnUploadCustomerSign');
        const statusEl = document.getElementById(type === 'sale' ? 'saleSignStatus' : 'customerSignStatus');

        fetch(`/api/documents/${docId}/${type}-sign/image`)
            .then(res => { if (!res.ok) return null; return res.blob(); })
            .then(blob => {
                if (!blob) return;
                imgEl.src = URL.createObjectURL(blob);
                imgEl.classList.remove('hidden');
                // 保留更換按鈕，不隐藏上傳區
                if (btn && !btn.disabled) btn.textContent = '更換簽名';
                if (statusEl) statusEl.textContent = '（已上傳）';
                if (type === 'sale') saleSignUploaded = true;
                else customerSignUploaded = true;
            })
            .catch(() => {});
    }

    // ==========================================
    // 簽名上傳邏輯（自動建立文件記錄後上傳）
    // ==========================================
    function bindSignatureUpload(btnId, fileInputId, signType) {
        const btn = document.getElementById(btnId);
        const fileInput = document.getElementById(fileInputId);
        if (!btn || !fileInput) return;

        btn.addEventListener('click', () => fileInput.click());

        fileInput.addEventListener('change', () => {
            const file = fileInput.files[0];
            if (!file) return;
            const formData = new FormData();
            formData.append('file', file);

            ensureDocument()
                .then(docId => fetch(`/api/documents/${docId}/${signType}-sign`, {
                    method: 'POST',
                    body: formData
                }))
                .then(res => { if (!res.ok) throw new Error('上傳失敗'); return res.json(); })
                .then(() => { loadSignatureImage(signType, currentDocumentId); })
                .catch(err => {
                    console.error('簽名上傳失敗:', err);
                    showToast('簽名上傳失敗，請再試一次！', 'error');
                });
            fileInput.value = '';
        });
    }

    bindSignatureUpload('btnUploadSaleSign', 'saleSignFile', 'sale');
    bindSignatureUpload('btnUploadCustomerSign', 'customerSignFile', 'customer');

    // 離開頁面時若尚未完整儲存，自動清除未完成的合約資料
    window.addEventListener('pagehide', function () {
        if (!isContractFullySaved && currentDocumentId) {
            const user = window.CurrentUser?.getCurrentUser?.();
            const empId = user?.employeeId;
            if (!empId) return;
            fetch(`/api/documents/${currentDocumentId}?employeeId=${encodeURIComponent(empId)}`, {
                method: 'DELETE',
                keepalive: true
            }).catch(() => {});
        }
    });
});