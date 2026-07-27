let allProcDocuments = [];
let currentProcDocPage = 1;
let currentDeleteDocumentId = null;
let currentAuthorizedEmployeeId = null;

document.addEventListener("DOMContentLoaded", function () {

    const todayStr = new Date().toISOString().split('T')[0];
    const getProcSearchDateTo = document.getElementById('getProcSearchDateTo');
    if (getProcSearchDateTo) {
        getProcSearchDateTo.max = todayStr;
        if (getProcSearchDateTo.value && getProcSearchDateTo.value > todayStr) {
            getProcSearchDateTo.value = todayStr;
        }
        getProcSearchDateTo.addEventListener('change', function () {
            if (getProcSearchDateTo.value && getProcSearchDateTo.value > todayStr) {
                getProcSearchDateTo.value = todayStr;
            }
        });
    }

    const getProcSearchDateFrom = document.getElementById('getProcSearchDateFrom');
    if (getProcSearchDateFrom) {
        getProcSearchDateFrom.max = todayStr;
        if (getProcSearchDateFrom.value && getProcSearchDateFrom.value > todayStr) {
            getProcSearchDateFrom.value = todayStr;
        }
        getProcSearchDateFrom.addEventListener('change', function () {
            if (getProcSearchDateFrom.value && getProcSearchDateFrom.value > todayStr) {
                getProcSearchDateFrom.value = todayStr;
            }
        });
    }

    fetchDocumentList();
    fetchEligibleProcurements();

    document.getElementById('getProcBtnSearch')?.addEventListener('click', applyProcFilters);
    document.getElementById('getProcSearchKeyword')?.addEventListener('keydown', function(e) {
        if (e.key === 'Enter') applyProcFilters();
    });
    fetch('/api/procurements')
        .then(r => r.json())
        .then(list => {
            const sel = document.getElementById('getProcSearchEmployee');
            if (!sel) return;
            const seen = new Set();
            list.forEach(p => {
                if (p.buyerEmployeeName && !seen.has(p.buyerEmployeeName)) {
                    seen.add(p.buyerEmployeeName);
                    const opt = document.createElement('option');
                    opt.value = p.buyerEmployeeName;
                    opt.textContent = p.buyerEmployeeName;
                    sel.appendChild(opt);
                }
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
                showToast('僅支援 PNG、JPG、PDF 格式的檔案！', 'warning');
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

    function fetchDocumentList() {
        const tbody = document.getElementById('documentProcurementListBody');
        if (!tbody) return;

        fetch('/api/documents/procurement')
            .then(response => {
                if (!response.ok) throw new Error('讀取文件列表失敗');
                return response.json();
            })
            .then(data => {
                allProcDocuments = data;
                tbody.innerHTML = '';

                data.forEach(doc => {
                    let formattedDate = doc.createdAt ? doc.createdAt.split('T')[0] : '-';
                    const rawNum = parseInt((doc.procurementId || '').replace(/\D/g, ''), 10);
                    const shortProcId = isNaN(rawNum) ? (doc.procurementId || '-') : 'PUR' + String(rawNum).padStart(3, '0');

                    const rowHtml = `
                    <tr class="border-b border-surface-border hover:bg-surface-container/50 transition-colors">
                        <td class="py-4 px-6">${shortProcId}</td>
                        <td class="py-4 px-6 text-on-surface-variant">${formattedDate}</td>
                        <td class="py-4 px-6">${doc.employeeName}</td>
                        <td class="py-4 px-6">${doc.sellerName}</td>
                        <td class="py-4 px-6 text-center">
                            <div class="erp-table-actions justify-center">
                                <button class="erp-btn-sm is-secondary" onclick="
                                const currentUser = window.CurrentUser?.getCurrentUser ? window.CurrentUser.getCurrentUser() : null;
                                if (currentUser?.token) { localStorage.setItem('carErpCurrentUser', JSON.stringify(currentUser)); }
                                window.open('/api/documents/${doc.documentId}/file', '_blank', 'noopener,noreferrer');
                                ">
                                    查看
                                </button>
                            </div>
                        </td>
                    </tr>
                    `;
                    tbody.insertAdjacentHTML('beforeend', rowHtml);
                });
                currentProcDocPage = 1;
                renderProcDocuments(data);
            })
            .catch(error => {
                console.error('讀取文件列表失敗:', error);
            });
    }

    function buildPageNumbers(current, total) {
        if (total <= 7) return Array.from({length: total}, (_, i) => i + 1);
        if (current <= 4) return [1, 2, 3, 4, 5, '...', total];
        if (current >= total - 3) return [1, '...', total - 4, total - 3, total - 2, total - 1, total];
        return [1, '...', current - 1, current, current + 1, '...', total];
    }

    function renderProcDocPagination(total, activePage, onPageChange) {
        const pageSize = 20;
        const totalPages = Math.max(1, Math.ceil(total / pageSize));
        const start = total === 0 ? 0 : (activePage - 1) * pageSize + 1;
        const end = Math.min(activePage * pageSize, total);
        const infoEl = document.getElementById('procDocPaginationInfo');
        if (infoEl) infoEl.textContent = total === 0 ? '目前無符合條件的資料' : `顯示第 ${start} 至 ${end} 筆，共 ${total} 筆資料`;
        const pagesEl = document.getElementById('procDocPaginationPages');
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

    function renderProcDocuments(docs) {
        const PAGE_SIZE = 20;
        const total = docs.length;
        const totalPages = Math.max(1, Math.ceil(total / PAGE_SIZE));
        if (currentProcDocPage > totalPages) currentProcDocPage = 1;
        const start = (currentProcDocPage - 1) * PAGE_SIZE;
        const pageItems = docs.slice(start, start + PAGE_SIZE);
        const tbody = document.getElementById('documentProcurementListBody');
        if (!tbody) return;
        tbody.innerHTML = '';
        pageItems.forEach(doc => {
            let formattedDate = doc.createdAt ? doc.createdAt.split('T')[0] : '-';
            const rawNum = parseInt((doc.procurementId || '').replace(/\D/g, ''), 10);
            const shortProcId = isNaN(rawNum) ? (doc.procurementId || '-') : 'PUR' + String(rawNum).padStart(3, '0');
            const rowHtml = `
                <tr class="border-b border-surface-border hover:bg-surface-container/50 transition-colors">
                    <td class="py-4 px-6">${shortProcId}</td>
                    <td class="py-4 px-6 text-on-surface-variant">${formattedDate}</td>
                    <td class="py-4 px-6">${doc.employeeName}</td>
                    <td class="py-4 px-6">${doc.sellerName}</td>
                    <td class="py-4 px-6 text-center">
                        <div class="erp-table-actions justify-center">
                            <button class="erp-btn-sm is-secondary" onclick="
                            const currentUser = window.CurrentUser?.getCurrentUser ? window.CurrentUser.getCurrentUser() : null;
                            if (currentUser?.token) { localStorage.setItem('carErpCurrentUser', JSON.stringify(currentUser)); }
                            window.open('/api/documents/${doc.documentId}/file', '_blank', 'noopener,noreferrer');
                            ">
                                查看
                            </button>
                        </div>
                    </td>
                </tr>
                `;
            tbody.insertAdjacentHTML('beforeend', rowHtml);
        });
        bindProtectedActionButtons();
        renderProcDocPagination(total, currentProcDocPage, (page) => { currentProcDocPage = page; renderProcDocuments(docs); });
    }

    function applyProcFilters() {
        const keyword = (document.getElementById('getProcSearchKeyword')?.value || '').trim().toLowerCase();
        const employee = document.getElementById('getProcSearchEmployee')?.value || '';
        const dateFrom = document.getElementById('getProcSearchDateFrom')?.value || '';
        const dateTo = document.getElementById('getProcSearchDateTo')?.value || '';
        const filtered = allProcDocuments.filter(doc => {
            if (keyword) {
                const rawNum = parseInt((doc.procurementId || '').replace(/\D/g, ''), 10);
                const shortId = isNaN(rawNum) ? (doc.procurementId || '') : 'PUR' + String(rawNum).padStart(3, '0');
                const matchProc = shortId.toLowerCase().includes(keyword) || (doc.procurementId || '').toLowerCase().includes(keyword);
                const matchSeller = (doc.sellerName || '').toLowerCase().includes(keyword);
                if (!matchProc && !matchSeller) return false;
            }
            if (employee && doc.employeeName !== employee) return false;
            if (dateFrom || dateTo) {
                const docDate = doc.createdAt ? doc.createdAt.split('T')[0] : '';
                if (dateFrom && docDate < dateFrom) return false;
                if (dateTo && docDate > dateTo) return false;
            }
            return true;
        });
        currentProcDocPage = 1;
        renderProcDocuments(filtered);
    }

    let procurementOptions = [];

    function fetchEligibleProcurements() {
        Promise.all([
            fetch('/api/procurements').then(response => response.json()),
            fetch('/api/documents/procurement').then(response => response.json())
        ])
            .then(([procurements, existingDocuments]) => {
                const documentedIds = existingDocuments.map(doc => doc.procurementId);

                procurementOptions = procurements.filter(procurement =>
                    procurement.procurementStatus === 'COMPLETED' && !documentedIds.includes(procurement.procurementId)
                );

                const select = document.getElementById('contractProcurementSelect');
                if (!select) return;

                procurementOptions.forEach(procurement => {
                    const option = document.createElement('option');
                    option.value = procurement.procurementId;
                    const rawNum = parseInt((procurement.procurementId || '').replace(/\D/g, ''), 10);
                    const shortId = isNaN(rawNum) ? procurement.procurementId : 'PUR' + String(rawNum).padStart(3, '0');
                    option.textContent = `${shortId} - ${procurement.sellerName}`;
                    select.appendChild(option);
                });
            })
            .catch(error => {
                console.error('讀取待簽名採購案失敗:', error);
            });
    }

    const btnSubmitContract = document.getElementById("btnSubmitContract");
    if (btnSubmitContract) {
        btnSubmitContract.addEventListener("click", function () {

            const selectedProcurementId = document.getElementById("contractProcurementSelect").value;
            const fileInput = document.getElementById("contractFile");
            const file = fileInput.files[0];

            if (!selectedProcurementId) {
                showToast("請選擇要上傳合約的採購案！", 'warning');
                return;
            }
            if (!file) {
                showToast("請選擇要上傳的檔案！", 'warning');
                return;
            }
            const allowedTypes = ['image/png', 'image/jpeg', 'application/pdf'];
            const allowedExts = /\.(png|jpg|jpeg|pdf)$/i;
            if (!allowedTypes.includes(file.type) && !allowedExts.test(file.name)) {
                showToast("僅支援 PNG、JPG、PDF 格式的檔案！", 'warning');
                fileInput.value = '';
                return;
            }

            const selectedProcurement = procurementOptions.find(p => p.procurementId === selectedProcurementId);

            const formData = new FormData();
            formData.append("file", file);

            fetch('/api/documents/upload', {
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
                        vehicleId: selectedProcurement.vehicleId,
                        procurementId: selectedProcurementId,
                        employeeId: currentUser.employeeId,
                        docType: "收車合約",
                        filePath: uploadResult.filePath,
                        note: ""
                    };

                    return fetch('/api/documents/procurement', {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify(requestBody)
                    });
                })
                .then(response => {
                    if (!response.ok) throw new Error('建立合約失敗');
                    showToast('合約已成功建立並存檔！', 'success');
                    document.getElementById('addDocumentModal')?.classList.replace('flex', 'hidden');
                    fetchDocumentList();
                })
                .catch(error => {
                    console.error('建立合約時發生錯誤:', error);
                    showToast('系統發生錯誤，無法建立合約！', 'error');
                });
        });
    }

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
        const tbody = document.getElementById('documentProcurementListBody');
        const viewButtons = tbody.querySelectorAll('[data-document-view]');
        const deleteButtons = tbody.querySelectorAll('[data-modal-open="deleteDocumentModal"]');

        viewButtons.forEach(function (btn) {
            btn.addEventListener("click", async function () {
                const documentId = btn.getAttribute("data-document-id");
                const employeeId = requestEmployeeId("查看");
                if (!employeeId) return;

                try {
                    await authorizeDocument(documentId, employeeId);
                    window.open('./docunent-get-vehicle-pdf-preview.html', '_blank');
                } catch (error) {
                    showToast(error.message, 'warning');
                }
            });
        });

        deleteButtons.forEach(function (btn) {
            btn.addEventListener("click", async function () {
                currentDeleteDocumentId = btn.getAttribute("data-document-id");
                const procurementId = btn.getAttribute("data-procurement-id");
                document.getElementById("deleteModalRecordId").textContent = procurementId;

                const modal = document.getElementById("deleteDocumentModal");
                modal.classList.remove("hidden");
                modal.classList.add("flex");
            });
        });
    }
    const btnConfirmDeleteDocument = document.getElementById("btnConfirmDeleteDocument");
    if (btnConfirmDeleteDocument) {
        btnConfirmDeleteDocument.addEventListener("click", function () {
            fetch(`/api/documents/${encodeURIComponent(currentDeleteDocumentId)}?employeeId=${encodeURIComponent(currentAuthorizedEmployeeId)}`, {
                method: 'DELETE'
            })
                .then(response => {
                    if (!response.ok) throw new Error('刪除失敗');
                    showToast('文件已刪除！', 'success');
                    fetchDocumentList();
                })
                .catch(error => {
                    console.error('刪除時發生錯誤:', error);
                    showToast('系統發生錯誤，無法刪除文件！', 'error');
                });
        });
    }
});
