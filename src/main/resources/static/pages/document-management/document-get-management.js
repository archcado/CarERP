let currentDeleteDocumentId = null;
let currentAuthorizedEmployeeId = null;

document.addEventListener("DOMContentLoaded", function () {

    fetchDocumentList();
    fetchEligibleProcurements();

    function fetchDocumentList() {
        const tbody = document.getElementById('documentProcurementListBody');
        if (!tbody) return;

        fetch('/api/documents/procurement')
            .then(response => {
                if (!response.ok) throw new Error('讀取文件列表失敗');
                return response.json();
            })
            .then(data => {
                tbody.innerHTML = '';

                data.forEach(doc => {
                    let formattedDate = doc.createdAt ? doc.createdAt.split('T')[0] : '-';

                    const rowHtml = `
                    <tr class="border-b border-surface-border hover:bg-surface-container/50 transition-colors">
                        <td class="py-4 px-6">${doc.procurementId}</td>
                        <td class="py-4 px-6 text-on-surface-variant">${formattedDate}</td>
                        <td class="py-4 px-6">${doc.sellerName}</td>
                        <td class="py-4 px-6">${doc.employeeName}</td>
                        <td class="py-4 px-6">
                            <div class="erp-table-actions">
                                <button class="erp-btn-sm is-secondary" data-document-view data-document-id="${doc.documentId}">
                                    查看
                                </button>
                                <button class="erp-btn-sm is-primary" data-modal-open="deleteDocumentModal" data-document-id="${doc.documentId}">
                                    刪除
                                </button>
                            </div>
                        </td>
                    </tr>
                    `;
                    tbody.insertAdjacentHTML('beforeend', rowHtml);
                });
                bindProtectedActionButtons();
            })
            .catch(error => {
                console.error('讀取文件列表失敗:', error);
            });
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
                    option.textContent = `${procurement.procurementId} - ${procurement.sellerName}`;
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
                alert("請選擇要上傳合約的採購案！");
                return;
            }
            if (!file) {
                alert("請選擇要上傳的檔案！");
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
                    alert('✅ 合約已成功建立並存檔！');
                    fetchDocumentList();
                })
                .catch(error => {
                    console.error('建立合約時發生錯誤:', error);
                    alert('系統發生錯誤，無法建立合約！');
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
                    alert(error.message);
                }
            });
        });

        deleteButtons.forEach(function (btn) {
            btn.addEventListener("click", async function () {
                currentDeleteDocumentId = btn.getAttribute("data-document-id");
                currentAuthorizedEmployeeId = requestEmployeeId("刪除");
                if (!currentAuthorizedEmployeeId) return;

                try {
                    await authorizeDocument(currentDeleteDocumentId, currentAuthorizedEmployeeId);
                } catch (error) {
                    currentDeleteDocumentId = null;
                    currentAuthorizedEmployeeId = null;
                    alert(error.message);
                    return;
                }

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
                    alert('✅ 文件已刪除！');
                    fetchDocumentList();
                })
                .catch(error => {
                    console.error('刪除時發生錯誤:', error);
                    alert('系統發生錯誤，無法刪除文件！');
                });
        });
    }
});
