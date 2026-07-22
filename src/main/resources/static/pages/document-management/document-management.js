let orderOptions = [];
<<<<<<< HEAD
let currentDeleteDocumentId = null;
=======
let allDocuments = [];
let currentDocPage = 1;
let currentDeleteDocumentId = null;
let currentAuthorizedEmployeeId = null;
>>>>>>> master

document.addEventListener("DOMContentLoaded", function () {

    fetchDocumentList();
    fetchEligibleOrders();

<<<<<<< HEAD
=======
    document.getElementById('docBtnSearch')?.addEventListener('click', applyDocFilters);
    document.getElementById('docSearchKeyword')?.addEventListener('keydown', function(e) {
        if (e.key === 'Enter') applyDocFilters();
    });
    fetch('/api/sales/salespersons')
        .then(r => r.json())
        .then(list => {
            const sel = document.getElementById('docSearchEmployee');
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
    // Dropzone 點擊與拖曳上傳
    // ==========================================
    const dropzone = document.getElementById('contractDropzone');
    const contractFileInput = document.getElementById('contractFile');
    const contractFileNameEl = document.getElementById('contractFileName');

    function showFileName(file) {
        if (contractFileNameEl) contractFileNameEl.textContent = '已選擇：' + file.name;
    }

    if (dropzone && contractFileInput) {
        dropzone.addEventListener('click', () => contractFileInput.click());

        dropzone.addEventListener('dragover', function (e) {
            e.preventDefault();
            dropzone.classList.add('bg-surface-container-low', 'border-secondary');
        });
        dropzone.addEventListener('dragleave', function () {
            dropzone.classList.remove('bg-surface-container-low', 'border-secondary');
        });
        dropzone.addEventListener('drop', function (e) {
            e.preventDefault();
            dropzone.classList.remove('bg-surface-container-low', 'border-secondary');
            const file = e.dataTransfer.files[0];
            if (!file) return;
            const allowedTypes = ['image/png', 'image/jpeg', 'application/pdf'];
            const allowedExts = /\.(png|jpg|jpeg|pdf)$/i;
            if (!allowedTypes.includes(file.type) && !allowedExts.test(file.name)) {
                alert('僅支援 PNG、JPG、PDF 格式的檔案！');
                return;
            }
            const dt = new DataTransfer();
            dt.items.add(file);
            contractFileInput.files = dt.files;
            showFileName(file);
        });

        contractFileInput.addEventListener('change', function () {
            if (contractFileInput.files[0]) showFileName(contractFileInput.files[0]);
        });
    }

>>>>>>> master
    function fetchDocumentList() {
        const tbody = document.getElementById('documentSalesListBody');
        if (!tbody) return;

        fetch('/api/documents/sales')
            .then(response => {
                if (!response.ok) throw new Error('讀取文件列表失敗');
                return response.json();
            })
            .then(data => {
<<<<<<< HEAD
=======
                allDocuments = data;
>>>>>>> master
                tbody.innerHTML = '';

                data.forEach(doc => {
                    let formattedDate = doc.createdAt ? doc.createdAt.split('T')[0] : '-';

<<<<<<< HEAD
=======
                    // 線上合約 → PDF預覽頁；離線上傳 → 直接開啟檔案
                    const isOnline = !doc.filePath || doc.filePath === 'ONLINE';
                    const viewUrl = isOnline
                        ? `/pages/order-management/order-pdf-preview.html?orderId=${doc.orderId}`
                        : `/api/documents/${doc.documentId}/file`;

>>>>>>> master
                    const rowHtml = `
                <tr class="border-b border-surface-border hover:bg-surface-container/50 transition-colors">
                    <td class="py-4 px-6">${doc.orderId}</td>
                    <td class="py-4 px-6 text-on-surface-variant">${formattedDate}</td>
<<<<<<< HEAD
                    <td class="py-4 px-6">${doc.customerName}</td>
                    <td class="py-4 px-6">${doc.employeeName}</td>
                    <td class="py-4 px-6">
                        <div class="erp-table-actions">
                            <button class="erp-btn-sm is-secondary" onclick="
                            window.open('../order-management/order-pdf-preview.html', '_blank');
                            ">
                                查看
                            </button>
                            <button class="erp-btn-sm is-primary" data-modal-open="deleteDocumentModal" data-document-id="${doc.documentId}">
=======
                    <td class="py-4 px-6">${doc.employeeName}</td>
                    <td class="py-4 px-6">${doc.customerName}</td>
                    <td class="py-4 px-6 text-center">
                        <div class="erp-table-actions justify-center">
                            <button class="erp-btn-sm is-secondary" onclick="
                            const currentUser = window.CurrentUser?.getCurrentUser ? window.CurrentUser.getCurrentUser() : null;
                            if (currentUser?.token) {
                                localStorage.setItem('carErpCurrentUser', JSON.stringify(currentUser));
                            }
                            window.open('${viewUrl}', '_blank', 'noopener,noreferrer');
                            ">
                                查看
                            </button>
                            <button class="erp-btn-sm is-primary" data-modal-open="deleteDocumentModal" data-document-id="${doc.documentId}" data-order-id="${doc.orderId}">
>>>>>>> master
                                刪除
                            </button>
                        </div>
                    </td>
                </tr>
                `;
                    tbody.insertAdjacentHTML('beforeend', rowHtml);
                });
<<<<<<< HEAD
                bindDeleteButtons();
=======
                currentDocPage = 1;
                renderDocuments(data);
>>>>>>> master
            })
            .catch(error => {
                console.error('讀取文件列表失敗:', error);
            });
    }
<<<<<<< HEAD
=======

    function buildPageNumbers(current, total) {
        if (total <= 7) return Array.from({length: total}, (_, i) => i + 1);
        if (current <= 4) return [1, 2, 3, 4, 5, '...', total];
        if (current >= total - 3) return [1, '...', total - 4, total - 3, total - 2, total - 1, total];
        return [1, '...', current - 1, current, current + 1, '...', total];
    }

    function renderDocPagination(total, activePage, onPageChange) {
        const pageSize = 20;
        const totalPages = Math.max(1, Math.ceil(total / pageSize));
        const start = total === 0 ? 0 : (activePage - 1) * pageSize + 1;
        const end = Math.min(activePage * pageSize, total);
        const infoEl = document.getElementById('docPaginationInfo');
        if (infoEl) infoEl.textContent = total === 0 ? '目前無符合條件的資料' : `顯示第 ${start} 至 ${end} 筆，共 ${total} 筆資料`;
        const pagesEl = document.getElementById('docPaginationPages');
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

    function renderDocuments(docs) {
        const PAGE_SIZE = 20;
        const total = docs.length;
        const totalPages = Math.max(1, Math.ceil(total / PAGE_SIZE));
        if (currentDocPage > totalPages) currentDocPage = 1;
        const start = (currentDocPage - 1) * PAGE_SIZE;
        const pageItems = docs.slice(start, start + PAGE_SIZE);
        const tbody = document.getElementById('documentSalesListBody');
        if (!tbody) return;
        tbody.innerHTML = '';
        pageItems.forEach(doc => {
            let formattedDate = doc.createdAt ? doc.createdAt.split('T')[0] : '-';
            const isOnline = !doc.filePath || doc.filePath === 'ONLINE';
            const viewUrl = isOnline
                ? `/pages/order-management/order-pdf-preview.html?orderId=${doc.orderId}`
                : `/api/documents/${doc.documentId}/file`;
            const rowHtml = `
                <tr class="border-b border-surface-border hover:bg-surface-container/50 transition-colors">
                    <td class="py-4 px-6">${doc.orderId}</td>
                    <td class="py-4 px-6 text-on-surface-variant">${formattedDate}</td>
                    <td class="py-4 px-6">${doc.employeeName}</td>
                    <td class="py-4 px-6">${doc.customerName}</td>
                    <td class="py-4 px-6 text-center">
                        <div class="erp-table-actions justify-center">
                            <button class="erp-btn-sm is-secondary" onclick="
                            const currentUser = window.CurrentUser?.getCurrentUser ? window.CurrentUser.getCurrentUser() : null;
                            if (currentUser?.token) {
                                localStorage.setItem('carErpCurrentUser', JSON.stringify(currentUser));
                            }
                            window.open('${viewUrl}', '_blank', 'noopener,noreferrer');
                            ">
                                查看
                            </button>
                            <button class="erp-btn-sm is-primary" data-modal-open="deleteDocumentModal" data-document-id="${doc.documentId}" data-order-id="${doc.orderId}">
                                刪除
                            </button>
                        </div>
                    </td>
                </tr>
                `;
            tbody.insertAdjacentHTML('beforeend', rowHtml);
        });
        bindProtectedActionButtons();
        renderDocPagination(total, currentDocPage, (page) => { currentDocPage = page; renderDocuments(docs); });
    }

    function applyDocFilters() {
        const keyword = (document.getElementById('docSearchKeyword')?.value || '').trim().toLowerCase();
        const employee = document.getElementById('docSearchEmployee')?.value || '';
        const dateFrom = document.getElementById('docSearchDateFrom')?.value || '';
        const dateTo = document.getElementById('docSearchDateTo')?.value || '';
        const filtered = allDocuments.filter(doc => {
            if (keyword) {
                const matchOrder = (doc.orderId || '').toLowerCase().includes(keyword);
                const matchCustomer = (doc.customerName || '').toLowerCase().includes(keyword);
                if (!matchOrder && !matchCustomer) return false;
            }
            if (employee && doc.employeeName !== employee) return false;
            if (dateFrom || dateTo) {
                const docDate = doc.createdAt ? doc.createdAt.split('T')[0] : '';
                if (dateFrom && docDate < dateFrom) return false;
                if (dateTo && docDate > dateTo) return false;
            }
            return true;
        });
        currentDocPage = 1;
        renderDocuments(filtered);
    }

>>>>>>> master
    function fetchEligibleOrders() {
        fetch('/api/orders')
            .then(response => {
                if (!response.ok) throw new Error('讀取訂單列表失敗');
                return response.json();
            })
            .then(data => {
                orderOptions = data.filter(order => order.orderStatus === 'COMPLETED' && !order.documentId);

                const select = document.getElementById('contractOrderSelect');
                if (!select) return;

                orderOptions.forEach(order => {
                    const option = document.createElement('option');
                    option.value = order.orderId;
                    option.textContent = `${order.orderId} - ${order.customerName}`;
                    select.appendChild(option);
                });
            })
            .catch(error => {
                console.error('讀取待簽名訂單失敗:', error);
            });
    }

    const btnSubmitContract = document.getElementById("btnSubmitContract");
    if (btnSubmitContract) {
        btnSubmitContract.addEventListener("click", function () {

            const selectedOrderId = document.getElementById("contractOrderSelect").value;
            const fileInput = document.getElementById("contractFile");
            const file = fileInput.files[0];

            if (!selectedOrderId) {
                alert("請選擇要上傳合約的訂單！");
                return;
            }
            if (!file) {
                alert("請選擇要上傳的檔案！");
                return;
            }
<<<<<<< HEAD
=======
            const allowedTypes = ['image/png', 'image/jpeg', 'application/pdf'];
            const allowedExts = /\.(png|jpg|jpeg|pdf)$/i;
            if (!allowedTypes.includes(file.type) && !allowedExts.test(file.name)) {
                alert("僅支援 PNG、JPG、PDF 格式的檔案！");
                fileInput.value = '';
                return;
            }
>>>>>>> master

            fetch(`/api/orders/${selectedOrderId}`)
                .then(response => {
                    if (!response.ok) throw new Error('無法取得訂單資料');
                    return response.json();
                })

                .then(orderDetail => {
                    const formData = new FormData();
                    formData.append("file", file);

                    return fetch('/api/documents/upload', {
                        method: 'POST',
                        body: formData
                    })
                        .then(response => {
                            if (!response.ok) throw new Error('檔案上傳失敗');
                            return response.json();
                        })

                        .then(uploadResult => {
                            const currentUser = window.CurrentUser.getCurrentUser();

                            const requestBody = {
                                vehicleId: orderDetail.vehicleId,
                                customerId: orderDetail.customerId,
                                orderId: selectedOrderId,
                                employeeId: currentUser.employeeId,
                                docType: "銷售合約",
                                filePath: uploadResult.filePath,
                                note: ""
                            };

                            return fetch('/api/documents/sales', {
                                method: 'POST',
                                headers: { 'Content-Type': 'application/json' },
                                body: JSON.stringify(requestBody)
                            });
                        });
                })

                .then(response => {
                    if (!response.ok) throw new Error('建立合約失敗');
                    alert('✅ 合約已成功建立並存檔！');
<<<<<<< HEAD
=======
                    document.getElementById('addDocumentModal')?.classList.replace('flex', 'hidden');
>>>>>>> master
                    fetchDocumentList();
                })
                .catch(error => {
                    console.error('建立合約時發生錯誤:', error);
                    alert('系統發生錯誤，無法建立合約！');
                });
        });
    }
<<<<<<< HEAD
    function bindDeleteButtons() {
        const tbody = document.getElementById('documentSalesListBody');
        const deleteButtons = tbody.querySelectorAll('[data-modal-open="deleteDocumentModal"]');

        deleteButtons.forEach(function (btn) {
            btn.addEventListener("click", function () {
                currentDeleteDocumentId = btn.getAttribute("data-document-id");
=======
    function requestEmployeeId(actionLabel) {
        const employeeId = window.prompt(`請輸入員工編號以${actionLabel}文件：`);
        return employeeId === null ? null : employeeId.trim();
    }

    function authorizeDocument(documentId, employeeId) {
        return fetch(`/api/documents/${encodeURIComponent(documentId)}/authorize`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ employeeId })
        }).then(response => {
            if (!response.ok) throw new Error('員工編號不符，或您沒有此文件的操作權限。');
        });
    }

    function bindProtectedActionButtons() {
        const tbody = document.getElementById('documentSalesListBody');
        const viewButtons = tbody.querySelectorAll('[data-document-view]');
        const deleteButtons = tbody.querySelectorAll('[data-modal-open="deleteDocumentModal"]');

        viewButtons.forEach(function (btn) {
            btn.addEventListener("click", async function () {
                const documentId = btn.getAttribute("data-document-id");
                const orderId = btn.getAttribute("data-order-id");
                const employeeId = requestEmployeeId("查看");
                if (!employeeId) return;

                try {
                    await authorizeDocument(documentId, employeeId);
                    window.open(`../order-management/order-pdf-preview.html?orderId=${encodeURIComponent(orderId)}`, '_blank');
                } catch (error) {
                    alert(error.message);
                }
            });
        });

        deleteButtons.forEach(function (btn) {
            btn.addEventListener("click", async function () {
                currentDeleteDocumentId = btn.getAttribute("data-document-id");
                const orderId = btn.getAttribute("data-order-id");
                document.getElementById("deleteModalRecordId").textContent = orderId;
>>>>>>> master

                const modal = document.getElementById("deleteDocumentModal");
                modal.classList.remove("hidden");
                modal.classList.add("flex");
            });
        });
    }

    const btnConfirmDeleteDocument = document.getElementById("btnConfirmDeleteDocument");
    if (btnConfirmDeleteDocument) {
        btnConfirmDeleteDocument.addEventListener("click", function () {
<<<<<<< HEAD
            fetch(`/api/documents/${currentDeleteDocumentId}`, {
=======
            fetch(`/api/documents/${encodeURIComponent(currentDeleteDocumentId)}?employeeId=${encodeURIComponent(currentAuthorizedEmployeeId)}`, {
>>>>>>> master
                method: 'DELETE'
            })
                .then(response => {
                    if (!response.ok) throw new Error('刪除失敗');
                    alert('✅ 文件已刪除！');
                    fetchDocumentList();
                })
                .catch(error => {
                    console.error('刪除時發生錯誤:', error);
                    alert('系統發生錯誤，無法刪除文件！');
                });
        });
    }

<<<<<<< HEAD
});
=======
});
>>>>>>> master
