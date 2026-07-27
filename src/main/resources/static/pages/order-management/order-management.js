
let allOrders = [];
let currentOrderPage = 1;
let currentEditOrderId = null;
let currentEditCustomerId = null;
let currentEditVehicleId = null;
let currentDeleteOrderId = null;
let currentAddCustomerId = null;
let currentAddVehicleId = null;
let currentAddSuggestedPrice = null;
let currentEditSuggestedPrice = null;
let currentOrderSortDirection = 'desc';
let currentFilteredOrders = [];

function isCompletedOrderStatus(status) {
    return status === 'COMPLETED' || status === '已成交';
}

function isOrderEditable(order) {
    if (!order) return true;
    return !(isCompletedOrderStatus(order.orderStatus) && Boolean(order.documentId));
}

// 待處理(PENDING) 尚未收訂金 -> 訂金欄位鎖住；已成交(COMPLETED) 才能填寫已付訂金
function applyDepositFieldLock(statusValue, depositInput) {
    if (!depositInput) return;
    const locked = !isCompletedOrderStatus(statusValue);
    depositInput.disabled = locked;
    depositInput.classList.toggle('bg-surface-container-low', locked);
    depositInput.classList.toggle('cursor-not-allowed', locked);
    depositInput.classList.toggle('opacity-70', locked);
}

// 使用者手動切換訂單狀態時：切回待處理要順便清空已填的訂金
function handleOrderStatusChange(statusSelect, depositInput) {
    if (!statusSelect || !depositInput) return;
    applyDepositFieldLock(statusSelect.value, depositInput);
    if (statusSelect.value === "PENDING") {
        depositInput.value = '';
    }
}

async function openAuthorizedContract(button) {
    const employeeId = await window.EmployeeIdDialog.request('查看合約');
    if (!employeeId) return;

    const normalizedEmployeeId = employeeId.trim();
    const currentUser = window.CurrentUser?.getCurrentUser?.();
    if (!currentUser?.employeeId || normalizedEmployeeId.toUpperCase() !== currentUser.employeeId.toUpperCase()) {
        showToast('員工編號與目前登入者不符。', 'warning');
        return;
    }

    const documentId = button.dataset.documentId;
    if (documentId) {
        const response = await fetch(`/api/documents/${encodeURIComponent(documentId)}/authorize`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ employeeId: normalizedEmployeeId })
        });
        if (!response.ok) {
            showToast('您沒有此合約的操作權限。', 'warning');
            return;
        }
    }

    window.open(button.dataset.contractUrl, '_blank', 'noopener,noreferrer');
}

function checkPriceLowWarning(priceInputId, warningId, suggestedPrice) {
    const warning = document.getElementById(warningId);
    if (!warning) return;
    if (suggestedPrice == null) { warning.classList.add('hidden'); return; }
    const input = document.getElementById(priceInputId);
    const val = input ? parseFloat(input.value.replace(/,/g, '').trim()) : NaN;
    if (!isNaN(val) && val > 0 && val < Number(suggestedPrice)) {
        warning.classList.remove('hidden');
    } else {
        warning.classList.add('hidden');
    }
}

document.addEventListener('click', function (event) {
    const button = event.target.closest('[data-contract-url]');
    if (!button) return;
    openAuthorizedContract(button).catch(error => {
        console.error('合約驗證失敗：', error);
        showToast('合約驗證失敗，請稍後再試。', 'error');
    });
});

//伊婷自己整理的js文件

//查看、編輯、刪除的事件綁定
//幫文件加入一個監聽事件，等 DOM 載入完成這件事發生後，就執行裡面的程式碼
document.addEventListener("DOMContentLoaded", function () {

    const todayStr = new Date().toISOString().split('T')[0];

    function enforceMinDate(input) {
        if (!input) return;
        input.min = todayStr;
        if (input.value && input.value < todayStr) {
            input.value = todayStr;
        }
        input.addEventListener('change', function () {
            if (input.value && input.value < todayStr) {
                input.value = todayStr;
            }
        });
    }

    const orderSearchDateTo = document.getElementById('searchDateTo');
    if (orderSearchDateTo) {
        orderSearchDateTo.max = todayStr;
        if (orderSearchDateTo.value && orderSearchDateTo.value > todayStr) {
            orderSearchDateTo.value = todayStr;
        }
        orderSearchDateTo.addEventListener('change', function () {
            if (orderSearchDateTo.value && orderSearchDateTo.value > todayStr) {
                orderSearchDateTo.value = todayStr;
            }
        });
    }

    const orderSearchDateFrom = document.getElementById('searchDateFrom');
    if (orderSearchDateFrom) {
        orderSearchDateFrom.max = todayStr;
        if (orderSearchDateFrom.value && orderSearchDateFrom.value > todayStr) {
            orderSearchDateFrom.value = todayStr;
        }
        orderSearchDateFrom.addEventListener('change', function () {
            if (orderSearchDateFrom.value && orderSearchDateFrom.value > todayStr) {
                orderSearchDateFrom.value = todayStr;
            }
        });
    }

    enforceMinDate(document.getElementById('addOrderDeliveryDate'));
    enforceMinDate(document.getElementById('editDeliveryDate'));

    const orderDateSortBtn = document.getElementById('orderDateSortBtn');
    const orderDateSortIcon = document.getElementById('orderDateSortIcon');

    function getOrderCreatedTimestamp(order) {
        const raw = order?.createdAt;
        if (!raw) return 0;
        const ts = Date.parse(raw);
        return Number.isNaN(ts) ? 0 : ts;
    }

    function sortOrdersByDate(orders) {
        return [...orders].sort((a, b) => {
            const diff = getOrderCreatedTimestamp(a) - getOrderCreatedTimestamp(b);
            return currentOrderSortDirection === 'desc' ? -diff : diff;
        });
    }

    function updateOrderDateSortButton() {
        if (orderDateSortIcon) {
            orderDateSortIcon.textContent = currentOrderSortDirection === 'desc' ? 'arrow_downward' : 'arrow_upward';
        }
        if (orderDateSortBtn) {
            orderDateSortBtn.setAttribute('aria-label', currentOrderSortDirection === 'desc' ? '日期排序：新到舊' : '日期排序：舊到新');
            orderDateSortBtn.title = currentOrderSortDirection === 'desc' ? '新到舊' : '舊到新';
        }
    }

    function renderSortedOrders() {
        renderOrders(sortOrdersByDate(currentFilteredOrders));
    }

    updateOrderDateSortButton();
    orderDateSortBtn?.addEventListener('click', function () {
        currentOrderSortDirection = currentOrderSortDirection === 'desc' ? 'asc' : 'desc';
        currentOrderPage = 1;
        updateOrderDateSortButton();
        renderSortedOrders();
    });

    // 1. 網頁載入後，第一件事就是去呼叫後端拿資料
    fetchOrderList();
    document.getElementById('btnSearch')?.addEventListener('click', applyFilters);
    document.getElementById('searchKeyword')?.addEventListener('keydown', function(e) {
        if (e.key === 'Enter') applyFilters();
    });
    // 動態載入業務列表
    fetch('/api/sales/salespersons')
        .then(r => r.json())
        .then(list => {
            const sel = document.getElementById('searchEmployee');
            if (!sel) return;
            list.forEach(sp => {
                const opt = document.createElement('option');
                opt.value = sp.employeeName;
                opt.textContent = sp.employeeName;
                sel.appendChild(opt);
            });
        })
        .catch(() => {});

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
                allOrders = data;
                currentFilteredOrders = data;
                tbody.innerHTML = ''; // 清空表格
                orderData = {}; // 清空全域變數

                data.forEach(order => {
                    orderData[order.orderId] = order;

                    const isCompleted = isCompletedOrderStatus(order.orderStatus);
                    let contractCell = '-';
                    if (isCompleted) {
                        const previewUrl = `/pages/order-management/order-pdf-preview.html?orderId=${order.orderId}`;
                        const currentUser = window.CurrentUser?.getCurrentUser ? window.CurrentUser.getCurrentUser() : null;
                        if (currentUser?.token) {
                            localStorage.setItem('carErpCurrentUser', JSON.stringify(currentUser));
                        }
                        if (order.documentId) {
                            // 已建立合約：判斷線上或離線
                            const isOnline = !order.filePath || order.filePath === 'ONLINE';
                            const contractUrl = isOnline
                                ? previewUrl
                                : `/api/documents/${order.documentId}/file`;
                            contractCell = `<button type="button" data-contract-url="${contractUrl}" data-document-id="${order.documentId}" class="text-primary underline">已簽署</button>`;
                        } else {
                            contractCell = `<button type="button" data-contract-url="${previewUrl}" data-document-id="" class="text-warning underline">待簽署</button>`;
                        }
                    }

                    // 判斷狀態標籤顏色 (配合你的畫面看起來是英文的 COMPLETED，你可以針對這個去調整條件)
                    let statusBadge = '';
                    if (order.orderStatus === '待處理' || order.orderStatus === 'PENDING') statusBadge = '<span class="erp-badge is-warning">待處理</span>';
                    else if (isCompleted) statusBadge = '<span class="erp-badge is-success">已成交</span>';
                    else if (order.orderStatus === '已取消' || order.orderStatus === 'CANCELLED') statusBadge = '<span class="erp-badge is-danger">已取消</span>';
                    else statusBadge = `<span class="erp-badge">${order.orderStatus}</span>`;

                    const isLockedForEdit = isCompleted && Boolean(order.documentId);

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
            <button class="erp-btn-sm is-secondary" data-modal-open="editOrderModal" data-order-id="${order.orderId}">${isLockedForEdit ? '編輯' : '編輯'}</button>
            <button class="erp-btn-sm is-primary" data-modal-open="deleteOrderModal" data-order-id="${order.orderId}">刪除</button>
          </div>
        </td>
      </tr>
    `;
                    tbody.insertAdjacentHTML('beforeend', rowHtml);
                });


                currentOrderPage = 1;
                renderSortedOrders();
            })
            .catch(error => {
                console.error('抓取資料失敗:', error);
            });
    }

    function buildPageNumbers(current, total) {
        if (total <= 7) return Array.from({length: total}, (_, i) => i + 1);
        if (current <= 4) return [1, 2, 3, 4, 5, '...', total];
        if (current >= total - 3) return [1, '...', total - 4, total - 3, total - 2, total - 1, total];
        return [1, '...', current - 1, current, current + 1, '...', total];
    }

    function renderPagination(infoId, pagesId, total, pageSize, activePage, onPageChange) {
        const totalPages = Math.max(1, Math.ceil(total / pageSize));
        const start = total === 0 ? 0 : (activePage - 1) * pageSize + 1;
        const end = Math.min(activePage * pageSize, total);
        const infoEl = document.getElementById(infoId);
        if (infoEl) infoEl.textContent = total === 0 ? '目前無符合條件的資料' : `顯示第 ${start} 至 ${end} 筆，共 ${total} 筆資料`;
        const pagesEl = document.getElementById(pagesId);
        if (!pagesEl) return;
        pagesEl.innerHTML = '';
        const prevBtn = document.createElement('button');
        prevBtn.className = 'w-8 h-8 flex items-center justify-center rounded text-on-surface-variant hover:bg-surface-container transition-colors disabled:opacity-50 erp-page';
        prevBtn.innerHTML = '<span class="material-symbols-outlined text-[20px]">chevron_left</span>';
        prevBtn.disabled = activePage <= 1;
        if (activePage > 1) prevBtn.addEventListener('click', () => onPageChange(activePage - 1));
        pagesEl.appendChild(prevBtn);
        buildPageNumbers(activePage, totalPages).forEach(p => {
            if (p === '...') {
                const span = document.createElement('span');
                span.className = 'w-8 h-8 flex items-center justify-center text-on-surface-variant font-label-sm text-label-sm';
                span.textContent = '...';
                pagesEl.appendChild(span);
            } else {
                const btn = document.createElement('button');
                btn.textContent = p;
                if (p === activePage) {
                    btn.className = 'w-8 h-8 flex items-center justify-center rounded bg-primary-container text-surface-bright font-label-sm text-label-sm erp-page is-active';
                } else {
                    btn.className = 'w-8 h-8 flex items-center justify-center rounded text-on-surface-variant hover:bg-surface-container transition-colors font-label-sm text-label-sm erp-page';
                    btn.addEventListener('click', () => onPageChange(p));
                }
                pagesEl.appendChild(btn);
            }
        });
        const nextBtn = document.createElement('button');
        nextBtn.className = 'w-8 h-8 flex items-center justify-center rounded text-on-surface-variant hover:bg-surface-container transition-colors erp-page';
        nextBtn.innerHTML = '<span class="material-symbols-outlined text-[20px]">chevron_right</span>';
        nextBtn.disabled = activePage >= totalPages;
        if (activePage < totalPages) nextBtn.addEventListener('click', () => onPageChange(activePage + 1));
        pagesEl.appendChild(nextBtn);
    }

    function renderOrders(orders) {
        const PAGE_SIZE = 20;
        const total = orders.length;
        const totalPages = Math.max(1, Math.ceil(total / PAGE_SIZE));
        if (currentOrderPage > totalPages) currentOrderPage = 1;
        const start = (currentOrderPage - 1) * PAGE_SIZE;
        const pageItems = orders.slice(start, start + PAGE_SIZE);
        const tbody = document.getElementById('orderListBody');
        if (!tbody) return;
        tbody.innerHTML = '';
        pageItems.forEach(order => {
            const isCompleted = isCompletedOrderStatus(order.orderStatus);
            let contractCell = '-';
            if (isCompleted) {
                const previewUrl = `/pages/order-management/order-pdf-preview.html?orderId=${order.orderId}`;
                const currentUser = window.CurrentUser?.getCurrentUser ? window.CurrentUser.getCurrentUser() : null;
                if (currentUser?.token) {
                    localStorage.setItem('carErpCurrentUser', JSON.stringify(currentUser));
                }
                if (order.documentId) {
                    const isOnline = !order.filePath || order.filePath === 'ONLINE';
                    const contractUrl = isOnline ? previewUrl : `/api/documents/${order.documentId}/file`;
                    contractCell = `<button type="button" data-contract-url="${contractUrl}" data-document-id="${order.documentId}" class="text-primary underline">已簽署</button>`;
                } else {
                    contractCell = `<button type="button" data-contract-url="${previewUrl}" data-document-id="" class="text-warning underline">待簽署</button>`;
                }
            }
            let statusBadge = '';
            if (order.orderStatus === '待處理' || order.orderStatus === 'PENDING') statusBadge = '<span class="erp-badge is-warning">待處理</span>';
            else if (isCompleted) statusBadge = '<span class="erp-badge is-success">已成交</span>';
            else if (order.orderStatus === '已取消' || order.orderStatus === 'CANCELLED') statusBadge = '<span class="erp-badge is-danger">已取消</span>';
            else statusBadge = `<span class="erp-badge">${order.orderStatus}</span>`;
            const isLockedForEdit = isCompleted && Boolean(order.documentId);
            let formattedDate = order.createdAt ? order.createdAt.split('T')[0] : '-';
            const rowHtml = `
      <tr class="hover:bg-surface-container-low/50 transition-colors group">
        <td class="font-body-md text-body-md py-4 px-6 text-primary font-medium">${order.orderId}</td>
        <td class="text-left font-body-md text-body-md py-4 px-6 text-on-surface-variant">${formattedDate}</td>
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
        bindModalEvents();
        renderPagination('orderPaginationInfo', 'orderPaginationPages', total, PAGE_SIZE, currentOrderPage,
            (page) => { currentOrderPage = page; renderOrders(orders); });
    }

    function applyFilters() {
        const keyword = (document.getElementById('searchKeyword')?.value || '').trim().toLowerCase();
        const status = document.getElementById('searchStatus')?.value || '';
        const employee = document.getElementById('searchEmployee')?.value || '';
        const dateFrom = document.getElementById('searchDateFrom')?.value || '';
        const dateTo = document.getElementById('searchDateTo')?.value || '';
        const contractStatus = document.getElementById('searchContractStatus')?.value || '';
        const filtered = allOrders.filter(order => {
            if (keyword) {
                const matchOrder = (order.orderId || '').toLowerCase().includes(keyword);
                const matchCustomer = (order.customerName || '').toLowerCase().includes(keyword);
                if (!matchOrder && !matchCustomer) return false;
            }
            if (status && order.orderStatus !== status) return false;
            if (employee && order.employeeName !== employee) return false;
            if (dateFrom || dateTo) {
                const orderDate = order.createdAt ? order.createdAt.split('T')[0] : '';
                if (dateFrom && orderDate < dateFrom) return false;
                if (dateTo && orderDate > dateTo) return false;
            }
            if (contractStatus === 'signed' && !order.documentId) return false;
            if (contractStatus === 'unsigned' && (order.documentId || order.orderStatus !== 'COMPLETED')) return false;
            return true;
        });
        currentFilteredOrders = filtered;
        currentOrderPage = 1;
        renderSortedOrders();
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

    // 訂單狀態切換時，同步鎖住/開放「已付訂金」欄位
    const addOrderStatusEl = document.getElementById("addOrderStatus");
    const addOrderDepositEl = document.getElementById("addOrderDeposit");
    if (addOrderStatusEl && addOrderDepositEl) {
        applyDepositFieldLock(addOrderStatusEl.value, addOrderDepositEl);
        addOrderStatusEl.addEventListener("change", function () {
            handleOrderStatusChange(addOrderStatusEl, addOrderDepositEl);
        });
    }

    const editStatusEl = document.getElementById("editStatus");
    const editDepositEl = document.getElementById("editDeposit");
    if (editStatusEl && editDepositEl) {
        editStatusEl.addEventListener("change", function () {
            handleOrderStatusChange(editStatusEl, editDepositEl);
        });
    }

    // ==========================================
    // 新增訂單表單錯誤輔助函數
    // ==========================================
    function clearAddOrderErrors() {
        const modal = document.getElementById('addOrderModal');
        if (!modal) return;
        modal.querySelectorAll('.field-error').forEach(function(el) { el.classList.remove('field-error'); });
        modal.querySelectorAll('.add-order-err').forEach(function(el) { el.remove(); });
    }

    function addOrderErrMsg(afterEl, text) {
        if (!afterEl) return;
        const next = afterEl.nextElementSibling;
        if (next && next.classList.contains('add-order-err')) return;
        const p = document.createElement('p');
        p.className = 'add-order-err';
        p.innerHTML = '<span class="material-symbols-outlined" style="font-size:13px;line-height:1.4;vertical-align:middle">error</span> ' + text;
        afterEl.insertAdjacentElement('afterend', p);
    }

    // 欄位變動時自動清除紅框
    ['addOrderPrice', 'addOrderDeposit', 'addOrderPayment', 'addOrderStatus', 'addOrderDeliveryDate'].forEach(function(id) {
        const el = document.getElementById(id);
        if (!el) return;
        ['input', 'change'].forEach(function(evt) {
            el.addEventListener(evt, function() {
                this.classList.remove('field-error');
                const errMsg = this.parentElement && this.parentElement.nextElementSibling;
                if (errMsg && errMsg.classList.contains('add-order-err')) errMsg.remove();
            });
        });
    });
    const _addCustInput = document.getElementById('orderModalCustomerInput');
    if (_addCustInput) {
        _addCustInput.addEventListener('input', function() {
            this.classList.remove('field-error');
            const card = document.getElementById('orderModalCustomerCard');
            if (card) {
                card.classList.remove('field-error');
                const err = card.nextElementSibling;
                if (err && err.classList.contains('add-order-err')) err.remove();
            }
        });
    }
    const _addPlateInput = document.getElementById('orderModalPlateInput');
    if (_addPlateInput) {
        _addPlateInput.addEventListener('input', function() {
            this.classList.remove('field-error');
            const card = document.getElementById('orderModalVehicleCard');
            if (card) {
                card.classList.remove('field-error');
                const err = card.nextElementSibling;
                if (err && err.classList.contains('add-order-err')) err.remove();
            }
        });
    }

    // ==========================================
    // 新增訂單的儲存邏輯
    // ==========================================
    const btnSubmitAddOrder = document.getElementById("btnSubmitAddOrder");
    if (btnSubmitAddOrder) {
        btnSubmitAddOrder.addEventListener("click", function () {
            clearAddOrderErrors();

            const priceVal    = document.getElementById("addOrderPrice").value.replace(/,/g, '').trim();
            const depositVal  = document.getElementById("addOrderDeposit").value.replace(/,/g, '').trim();
            const paymentVal  = document.getElementById("addOrderPayment").value;
            const statusVal   = document.getElementById("addOrderStatus").value;
            const deliveryVal = document.getElementById("addOrderDeliveryDate").value;

            let hasError = false;
            let firstErrorEl = null;

            function markErr(el, afterEl, msg) {
                hasError = true;
                if (el) {
                    el.classList.add('field-error');
                    if (!firstErrorEl) firstErrorEl = el;
                }
                addOrderErrMsg(afterEl, msg);
            }

            // 客戶驗證
            if (!currentAddCustomerId) {
                const ci = document.getElementById('orderModalCustomerInput');
                const cc = document.getElementById('orderModalCustomerCard');
                if (ci) { ci.classList.add('field-error'); if (!firstErrorEl) firstErrorEl = ci; }
                if (cc) cc.classList.add('field-error');
                addOrderErrMsg(cc, '請先輸入客戶姓名並點擊「一鍵帶入」');
                hasError = true;
            }

            // 車輛驗證
            if (!currentAddVehicleId) {
                const pi = document.getElementById('orderModalPlateInput');
                const vc = document.getElementById('orderModalVehicleCard');
                if (pi) { pi.classList.add('field-error'); if (!firstErrorEl) firstErrorEl = pi; }
                if (vc) vc.classList.add('field-error');
                addOrderErrMsg(vc, '請先輸入車牌號碼並點擊「一鍵帶入」');
                hasError = true;
            }

            // 成交價格
            const priceEl = document.getElementById("addOrderPrice");
            if (!priceVal || parseFloat(priceVal) <= 0) {
                markErr(priceEl, priceEl && priceEl.parentElement, '成交價格不可為空白或 0');
            }

            // 訂單狀態
            const statusEl = document.getElementById("addOrderStatus");
            if (!statusVal) {
                markErr(statusEl, statusEl && statusEl.parentElement, '請選擇訂單狀態');
            }

            // 已付訂金（已成交才檢查）
            const depositEl = document.getElementById("addOrderDeposit");
            if (statusVal === "COMPLETED" && (depositVal === '' || parseFloat(depositVal) <= 0)) {
                markErr(depositEl, depositEl && depositEl.parentElement, '訂單已成交，必須填寫已付訂金（大於 0）');
            }

            // 付款方式
            const paymentEl = document.getElementById("addOrderPayment");
            if (!paymentVal) {
                markErr(paymentEl, paymentEl && paymentEl.parentElement, '請選擇付款方式');
            }

            // 預計交車日期
            const deliveryEl = document.getElementById("addOrderDeliveryDate");
            if (!deliveryVal) {
                markErr(deliveryEl, deliveryEl && deliveryEl.parentElement, '請選擇預計交車日期');
            } else if (deliveryVal < todayStr) {
                deliveryEl.value = todayStr;
                markErr(deliveryEl, deliveryEl && deliveryEl.parentElement, '預計交車日期不可早於今天，已自動修正');
            }

            if (hasError) {
                showToast('請完成所有必填欄位後再儲存', 'warning');
                if (firstErrorEl) {
                    firstErrorEl.scrollIntoView({ behavior: 'smooth', block: 'center' });
                }
                return;
            }

            const requestBody = {
                customerId: currentAddCustomerId,
                vehicleId: currentAddVehicleId,
                totalAmount: parseFloat(document.getElementById("addOrderPrice").value.replace(/,/g, '') || 0),
                depositAmount: statusVal === "PENDING" ? 0 : parseFloat(depositVal || 0),
                paymentMethod: document.getElementById("addOrderPayment").value,
                deliveryDate: document.getElementById("addOrderDeliveryDate").value,
                orderStatus: document.getElementById("addOrderStatus").value,
                note: document.getElementById("addOrderNotes").value
            };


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
                    showToast(`訂單新增成功！編號為：${savedOrder.orderId}`, 'success');

                    // 關閉 Modal
                    let addModal = document.getElementById("addOrderModal");
                    if (addModal) {
                        addModal.classList.remove("flex");
                        addModal.classList.add("hidden");
                    }

                    // 重新整理列表：強制切回「新到舊」，確保新訂單顯示在最上方
                    currentOrderSortDirection = 'desc';
                    updateOrderDateSortButton();
                    fetchOrderList();

                    // 清空表單
                    clearAddOrderErrors();
                    document.getElementById("orderModalCustomerInput").value = '';
                    document.getElementById("orderModalPlateInput").value = '';
                    document.getElementById("addOrderPrice").value = '';
                    document.getElementById("addOrderDeposit").value = '';
                    document.getElementById("addOrderNotes").value = '';
                    document.getElementById("customerDataState").classList.add("hidden");
                    document.getElementById("customerEmptyState").classList.remove("hidden");
                    document.getElementById("vehicleDataState").classList.add("hidden");
                    document.getElementById("vehicleEmptyState").classList.remove("hidden");
                    currentAddCustomerId = null;
                    currentAddVehicleId = null;
                    currentAddSuggestedPrice = null;
                    const _addW = document.getElementById('addPriceLowWarning');
                    if (_addW) _addW.classList.add('hidden');
                })
                .catch(error => {
                    console.error('儲存時發生錯誤:', error);
                    showToast('系統發生錯誤，無法新增訂單！', 'error');
                });
        });
    }

    // ==========================================
    // 編輯訂單表單錯誤輔助函數
    // ==========================================
    function clearEditOrderErrors() {
        const modal = document.getElementById('editOrderModal');
        if (!modal) return;
        modal.querySelectorAll('.field-error').forEach(function(el) { el.classList.remove('field-error'); });
        modal.querySelectorAll('.add-order-err').forEach(function(el) { el.remove(); });
    }

    ['editPrice', 'editDeposit', 'editPayment', 'editStatus', 'editDeliveryDate'].forEach(function(id) {
        const el = document.getElementById(id);
        if (!el) return;
        ['input', 'change'].forEach(function(evt) {
            el.addEventListener(evt, function() {
                this.classList.remove('field-error');
                const errMsg = this.parentElement && this.parentElement.nextElementSibling;
                if (errMsg && errMsg.classList.contains('add-order-err')) errMsg.remove();
            });
        });
    });

    // 成交價格低於建議售價即時提示
    document.getElementById('addOrderPrice')?.addEventListener('input', function() {
        checkPriceLowWarning('addOrderPrice', 'addPriceLowWarning', currentAddSuggestedPrice);
    });
    document.getElementById('editPrice')?.addEventListener('input', function() {
        checkPriceLowWarning('editPrice', 'editPriceLowWarning', currentEditSuggestedPrice);
    });

    const btnSubmitEditOrder = document.getElementById("btnSubmitEditOrder");
    if (btnSubmitEditOrder) {
        btnSubmitEditOrder.addEventListener("click", function () {

            const currentOrder = orderData?.[currentEditOrderId];
            if (currentOrder && !isOrderEditable(currentOrder)) {
                showToast('此訂單已成交且合約已建檔，無法再編輯。', 'warning');
                return;
            }

            clearEditOrderErrors();

            const editPriceVal    = document.getElementById("editPrice").value.replace(/,/g, '').trim();
            const editDepositVal  = document.getElementById("editDeposit").value.replace(/,/g, '').trim();
            const editStatusVal   = document.getElementById("editStatus").value;
            const editDeliveryVal = document.getElementById("editDeliveryDate").value;

            let hasError = false;
            let firstErrorEl = null;

            function markEditErr(el, afterEl, msg) {
                hasError = true;
                if (el) {
                    el.classList.add('field-error');
                    if (!firstErrorEl) firstErrorEl = el;
                }
                addOrderErrMsg(afterEl, msg);
            }

            // 成交價格
            const priceEl = document.getElementById("editPrice");
            if (!editPriceVal || parseFloat(editPriceVal) <= 0) {
                markEditErr(priceEl, priceEl && priceEl.parentElement, '成交價格不可為空白或 0');
            }

            // 已付訂金（已成交才檢查）
            const depositEl = document.getElementById("editDeposit");
            if (editStatusVal === "COMPLETED" && (editDepositVal === '' || parseFloat(editDepositVal) <= 0)) {
                markEditErr(depositEl, depositEl && depositEl.parentElement, '訂單已成交，必須填寫已付訂金（大於 0）');
            }

            // 預計交車日期
            const deliveryEl = document.getElementById("editDeliveryDate");
            if (!editDeliveryVal) {
                markEditErr(deliveryEl, deliveryEl && deliveryEl.parentElement, '請選擇預計交車日期');
            } else if (editDeliveryVal < todayStr) {
                deliveryEl.value = todayStr;
                markEditErr(deliveryEl, deliveryEl && deliveryEl.parentElement, '預計交車日期不可早於今天，已自動修正');
            }

            if (hasError) {
                showToast('請完成所有必填欄位後再儲存', 'warning');
                if (firstErrorEl) {
                    firstErrorEl.scrollIntoView({ behavior: 'smooth', block: 'center' });
                }
                return;
            }

            const requestBody = {
                customerId: currentEditCustomerId,
                customerName: document.getElementById("editCustomerInput").value,
                vehicleId: currentEditVehicleId,
                totalAmount: parseFloat(document.getElementById("editPrice").value.replace(/,/g, '') || 0),
                depositAmount: editStatusVal === "PENDING" ? 0 : parseFloat(editDepositVal || 0),
                paymentMethod: document.getElementById("editPayment").value,
                deliveryDate: document.getElementById("editDeliveryDate").value,
                orderStatus: editStatusVal,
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
                    showToast('訂單更新成功！', 'success');
                    // 驗證通過、儲存成功後才關閉 Modal
                    const editModal = document.getElementById('editOrderModal');
                    if (editModal) {
                        editModal.classList.remove('flex');
                        editModal.classList.add('hidden');
                    }
                    fetchOrderList(); // 重新整理列表
                })
                .catch(error => {
                    console.error('更新時發生錯誤:', error);
                    showToast('系統發生錯誤，無法更新訂單！', 'error');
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
                    showToast('訂單已刪除！', 'success');
                    fetchOrderList(); // 重新整理列表
                })
                .catch(error => {
                    console.error('刪除時發生錯誤:', error);
                    showToast('系統發生錯誤，無法刪除訂單！', 'error');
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
            const orderId = btn.getAttribute("data-order-id");
            const currentOrder = orderData?.[orderId];
            const isLockedForEdit = currentOrder && !isOrderEditable(currentOrder);
            if (isLockedForEdit) {
                openEditModal(btn, true);
            } else {
                openEditModal(btn, false);
            }
        } else if (openid === "deleteOrderModal") {
            let orderId = btn.getAttribute("data-order-id");
            const currentOrder = orderData?.[orderId];
            if (currentOrder && isCompletedOrderStatus(currentOrder.orderStatus)) {
                result.classList.remove("flex");
                result.classList.add("hidden");
                showToast('已成交的訂單不可刪除。', 'warning');
                return;
            }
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
                    const createdDate = detailData.createdAt ? detailData.createdAt.split('T')[0] : '-';
                    document.getElementById("viewOrderDate").textContent
                        = "建立日期：" + createdDate;
                    // 帶入訂單資訊
                    document.getElementById("viewOrderCustomerName").textContent = detailData.customerName;
                    document.getElementById("viewOrderCustomerPhone").textContent = detailData.customerPhone;
                    document.getElementById("viewOrderCustomerEmail").textContent = detailData.customerEmail;
                    document.getElementById("viewOrderCustomerSales").textContent = detailData.employeeName;
                    document.getElementById("viewOrderCustomerStatus").textContent =
                        detailData.orderStatus === "COMPLETED" ? "已成交" :
                            detailData.orderStatus === "PENDING" ? "待處理" :
                                detailData.orderStatus === "CANCELLED" ? "已取消" :
                                    detailData.orderStatus;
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
                    showToast('無法讀取訂單明細資料！', 'error');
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
    function openEditModal(btn, isReadOnlyMode = false) {
        clearEditOrderErrors();
        let editorderid = btn.getAttribute("data-order-id");
        currentEditOrderId = editorderid; // 記住現在編輯的是哪一筆

        if (editorderid) {
            const currentOrder = orderData?.[editorderid];
            const lockedForEdit = Boolean(currentOrder) && !isOrderEditable(currentOrder);
            const shouldDisable = isReadOnlyMode || lockedForEdit;

            const formElements = [
                document.getElementById("editCustomerInput"),
                document.getElementById("editPayment"),
                document.getElementById("editDeliveryDate"),
                document.getElementById("editPlateInput"),
                document.getElementById("editPrice"),
                document.getElementById("editDeposit"),
                document.getElementById("editStatus"),
                document.getElementById("editNotes")
            ];

            formElements.forEach(el => {
                if (!el) return;
                el.disabled = shouldDisable;
                el.classList.toggle('bg-surface-container-low', shouldDisable);
                el.classList.toggle('cursor-not-allowed', shouldDisable);
                el.classList.toggle('opacity-70', shouldDisable);
            });

            const actionButton = document.getElementById("btnSubmitEditOrder");
            if (actionButton) {
                actionButton.disabled = shouldDisable;
                actionButton.classList.toggle('opacity-50', shouldDisable);
                actionButton.classList.toggle('cursor-not-allowed', shouldDisable);
            }

            fetch(`/api/orders/${editorderid}`)
                .then(response => {
                    if (!response.ok) throw new Error('無法取得訂單明細');
                    return response.json();
                })
                .then(detailData => {
                    document.getElementById("editOrderSubtitle").textContent
                        = "訂單編號：" + editorderid.replace("ORD", "ORD-");
                    document.getElementById("editOrderDate").textContent
                        = "建立日期：" + (detailData.createdAt ? detailData.createdAt.split('T')[0] : '-');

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
                    document.getElementById("editVehicleTitle").textContent = (detailData.brand || '') + ' ' + (detailData.modelName || '');
                    document.getElementById("editVehicleColor").textContent = "車色：" + detailData.color;
                    const editSuggestedPriceText = detailData.suggestedPrice != null
                        ? "建議售價：NT$ " + Number(detailData.suggestedPrice).toLocaleString()
                        : "建議售價：-";
                    document.getElementById("editVehicleModel").textContent = editSuggestedPriceText;
                    currentEditSuggestedPrice = detailData.suggestedPrice != null ? Number(detailData.suggestedPrice) : null;

                    // 成交資訊
                    document.getElementById("editPrice").value = detailData.totalAmount;
                    checkPriceLowWarning('editPrice', 'editPriceLowWarning', currentEditSuggestedPrice);
                    document.getElementById("editDeposit").value = detailData.depositAmount;
                    document.getElementById("editPayment").value = detailData.paymentMethod;
                    document.getElementById("editDeliveryDate").value = detailData.deliveryDate;
                    if (detailData.deliveryDate && detailData.deliveryDate < todayStr) {
                        document.getElementById("editDeliveryDate").value = todayStr;
                    }
                    document.getElementById("editNotes").value = detailData.note;
                    document.getElementById("editStatus").value = detailData.orderStatus;
                    if (!shouldDisable) {
                        applyDepositFieldLock(detailData.orderStatus, document.getElementById("editDeposit"));
                    }
                })
                .catch(error => {
                    console.error('讀取編輯資料發生錯誤:', error);
                    showToast('無法讀取訂單資料！', 'error');
                });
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

function applyCustomerSelection(customerData, targetPrefix) {
    const nameElem = document.getElementById(`${targetPrefix}CustomerName`);
    const phoneElem = document.getElementById(`${targetPrefix}CustomerPhone`);
    const emailElem = document.getElementById(`${targetPrefix}CustomerEmail`);
    const salesElem = document.getElementById(`${targetPrefix}Sales`);
    const inputElem = targetPrefix === 'edit'
        ? document.getElementById('editCustomerInput')
        : document.getElementById('orderModalCustomerInput');

    const selectedName = customerData.customerName || customerData.customerId || '-';

    if (nameElem) nameElem.textContent = selectedName;
    if (phoneElem) phoneElem.textContent = "聯絡電話：" + (customerData.phone || '-');
    if (emailElem) emailElem.textContent = "電子郵件：" + (customerData.email || '-');
    if (salesElem) salesElem.textContent = "業務：" + (customerData.salespersonName || '無');
    if (inputElem) inputElem.value = selectedName;

    if (targetPrefix === 'edit') {
        currentEditCustomerId = customerData.customerId || null;
    } else if (targetPrefix === 'addOrder') {
        currentAddCustomerId = customerData.customerId || null;
        // 清除客戶欄位錯誤提示
        const ci = document.getElementById('orderModalCustomerInput');
        const cc = document.getElementById('orderModalCustomerCard');
        if (ci) ci.classList.remove('field-error');
        if (cc) {
            cc.classList.remove('field-error');
            const err = cc.nextElementSibling;
            if (err && err.classList.contains('add-order-err')) err.remove();
        }
    }
}

function showCustomerSelectionModal(customerList, targetPrefix) {
    const modal = document.getElementById('customerPickerModal');
    const list  = document.getElementById('customerPickerList');
    if (!modal || !list) return;

    // 建立清單項目
    list.innerHTML = '';
    customerList.forEach(function (customer) {
        const name  = customer.customerName || customer.customerId || '-';
        const phone = customer.phone || '-';
        const li = document.createElement('li');
        li.className = 'flex items-center gap-3 px-6 py-4 hover:bg-surface-container cursor-pointer transition-colors group';
        li.innerHTML =
            '<span class="w-9 h-9 rounded-full bg-primary-container flex items-center justify-center shrink-0">' +
            '<span class="material-symbols-outlined text-[18px] text-on-primary-container">person</span></span>' +
            '<div class="min-w-0 flex-1">' +
            '<p class="font-label-md text-label-md text-on-surface truncate">' + name + '</p>' +
            '<p class="font-body-sm text-body-sm text-on-surface-variant">' + phone + '</p>' +
            '</div>' +
            '<span class="material-symbols-outlined text-[18px] text-on-surface-variant opacity-0 group-hover:opacity-100 transition-opacity">chevron_right</span>';
        li.addEventListener('click', function () {
            closeCustomerPicker();
            applyCustomerSelection(customer, targetPrefix);
        });
        list.appendChild(li);
    });

    // 顯示
    modal.classList.remove('hidden');
    modal.classList.add('flex');

    function closeCustomerPicker() {
        modal.classList.remove('flex');
        modal.classList.add('hidden');
        document.getElementById('customerPickerClose').removeEventListener('click', closeCustomerPicker);
        document.getElementById('customerPickerCancel').removeEventListener('click', closeCustomerPicker);
    }

    document.getElementById('customerPickerClose').addEventListener('click', closeCustomerPicker);
    document.getElementById('customerPickerCancel').addEventListener('click', closeCustomerPicker);
}

window.orderModalFillCustomer = function () {
    const inputValue = document.getElementById("orderModalCustomerInput").value;

    if (!inputValue) {
        showToast("請先輸入客戶姓名！", 'warning');
        return;
    }

    fetch(`/api/orders/customers/search?name=${encodeURIComponent(inputValue)}`)
        .then(response => {
            if (!response.ok) throw new Error('找不到此客戶');
            return response.json();
        })
        .then(customerList => {
            if (!Array.isArray(customerList) || customerList.length === 0) {
                showToast("找不到該客戶資料，請確認姓名是否正確！", 'warning');
                return;
            }

            document.getElementById("customerEmptyState").classList.add("hidden");
            document.getElementById("customerDataState").classList.remove("hidden");

            if (customerList.length === 1) {
                applyCustomerSelection(customerList[0], 'addOrder');
                return;
            }

            showCustomerSelectionModal(customerList, 'addOrder');
        })
        .catch(error => {
            console.error('查詢客戶失敗:', error);
            showToast("找不到該客戶資料，請確認姓名是否正確！", 'warning');
        });
};

window.editModalFillCustomer = function () {
    const inputValue = document.getElementById("editCustomerInput").value;

    if (!inputValue) {
        showToast("請先輸入客戶姓名！", 'warning');
        return;
    }

    fetch(`/api/orders/customers/search?name=${encodeURIComponent(inputValue)}`)
        .then(response => {
            if (!response.ok) throw new Error('找不到此客戶');
            return response.json();
        })
        .then(customerList => {
            if (!Array.isArray(customerList) || customerList.length === 0) {
                showToast("找不到該客戶資料，請確認姓名是否正確！", 'warning');
                return;
            }

            if (customerList.length === 1) {
                applyCustomerSelection(customerList[0], 'edit');
                return;
            }

            showCustomerSelectionModal(customerList, 'edit');
        })
        .catch(error => {
            console.error('查詢客戶失敗:', error);
            showToast("找不到該客戶資料，請確認姓名是否正確！", 'warning');
        });
};

window.orderModalFillVehicle = function () {
    const inputValue = document.getElementById("orderModalPlateInput").value;

    if (!inputValue) {
        showToast("請先輸入車牌號碼！", 'warning');
        return;
    }

    currentAddVehicleId = null;
    currentAddSuggestedPrice = null;
    const _addPriceWarn = document.getElementById('addPriceLowWarning');
    if (_addPriceWarn) _addPriceWarn.classList.add('hidden');

    fetch(`/api/vehicles/search-by-plate?plate=${encodeURIComponent(inputValue)}`)
        .then(response => {
            if (response.status === 404) {
                showToast("查無此車牌，請確認輸入是否正確！", 'warning');
                return null;
            }
            return response.json().then(data => ({ ok: response.ok, data }));
        })
        .then(result => {
            if (!result) return;
            const { data } = result;
            document.getElementById("vehicleEmptyState").classList.add("hidden");
            document.getElementById("vehicleDataState").classList.remove("hidden");
            document.getElementById("addOrderVehicleTitle").textContent = (data.brand || '') + ' ' + (data.modelName || '');
            document.getElementById("addOrderVehicleColor").textContent = "車色：" + (data.color || '-');
            const suggestedPriceText = data.suggestedPrice != null
                ? "建議售價：NT$ " + Number(data.suggestedPrice).toLocaleString()
                : "建議售價：-";
            document.getElementById("addOrderVehicleModel").textContent = suggestedPriceText;

            const availabilityBadge = document.getElementById("addOrderVehicleAvailabilityBadge");
            const isAvailable = data.available === true;
            const advisoryMessage = typeof data.unavailableReason === 'string' ? data.unavailableReason.trim() : '';

            if (availabilityBadge) {
                availabilityBadge.className = isAvailable
                    ? "inline-flex items-center px-2.5 py-1 rounded-full text-label-sm font-label-sm bg-secondary-fixed text-on-secondary-fixed-variant"
                    : "inline-flex items-center px-2.5 py-1 rounded-full text-label-sm font-label-sm bg-error-container text-error";
                availabilityBadge.textContent = isAvailable ? "可帶入" : "已鎖定";
            }

            if (!isAvailable) {
                currentAddVehicleId = null;
                showToast(advisoryMessage || "此車輛目前無法帶入！", 'warning');
                return;
            }

            currentAddVehicleId = data.vehicleId;
            currentAddSuggestedPrice = data.suggestedPrice != null ? Number(data.suggestedPrice) : null;
            checkPriceLowWarning('addOrderPrice', 'addPriceLowWarning', currentAddSuggestedPrice);
            // 清除車輛欄位錯誤提示
            const pi = document.getElementById('orderModalPlateInput');
            const vc = document.getElementById('orderModalVehicleCard');
            if (pi) pi.classList.remove('field-error');
            if (vc) {
                vc.classList.remove('field-error');
                const err = vc.nextElementSibling;
                if (err && err.classList.contains('add-order-err')) err.remove();
            }
            if (advisoryMessage) {
                showToast(advisoryMessage, 'info');
            }
        })
        .catch(error => {
            console.error('查詢車輛失敗:', error);
            showToast("查詢車輛時發生錯誤！", 'error');
        });
};

window.editModalFillVehicle = function () {
    const inputValue = document.getElementById("editPlateInput").value;

    if (!inputValue) {
        showToast("請先輸入車牌號碼！", 'warning');
        return;
    }

    currentEditVehicleId = null;
    currentEditSuggestedPrice = null;
    const _editPriceWarn = document.getElementById('editPriceLowWarning');
    if (_editPriceWarn) _editPriceWarn.classList.add('hidden');

    fetch(`/api/vehicles/search-by-plate?plate=${encodeURIComponent(inputValue)}`)
        .then(response => {
            if (response.status === 404) {
                showToast("查無此車牌，請確認輸入是否正確！", 'warning');
                return null;
            }
            return response.json().then(data => ({ ok: response.ok, data }));
        })
        .then(result => {
            if (!result) return;
            const { data } = result;
            const isAvailable = data.available === true;
            if (!isAvailable) {
                showToast(data.unavailableReason || "此車輛目前無法帶入！", 'warning');
                return;
            }
            currentEditVehicleId = data.vehicleId;
            document.getElementById("editVehicleTitle").textContent = (data.brand || '') + ' ' + (data.modelName || '');
            document.getElementById("editVehicleColor").textContent = "車色：" + (data.color || '-');
            const editPlateSuggestedPriceText = data.suggestedPrice != null
                ? "建議售價：NT$ " + Number(data.suggestedPrice).toLocaleString()
                : "建議售價：-";
            document.getElementById("editVehicleModel").textContent = editPlateSuggestedPriceText;
            currentEditSuggestedPrice = data.suggestedPrice != null ? Number(data.suggestedPrice) : null;
            checkPriceLowWarning('editPrice', 'editPriceLowWarning', currentEditSuggestedPrice);
        })
        .catch(error => {
            console.error('查詢車輛失敗:', error);
            showToast("查詢車輛時發生錯誤！", 'error');
        });
};
