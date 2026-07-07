//假資料
const orderData = {
    'ORD001': { name: '王大明', phone: '0912-111-222', email: 'daming.wang@example.com', payment: 'cash', plate: 'TST-0001', vehicleTitle: '2020 Porsche Taycan 4S', vehicleColor: '車色：白色', vehicleModel: '年份／型號：2020 / Taycan 4S', price: '600,000', deposit: '60,000', delivery: '2026-07-01', notes: '' },
    'ORD002': { name: '李大媽', phone: '0912-345-678', email: 'dama.lee@example.com', payment: 'cash', plate: 'ABC-1234', vehicleTitle: '2020 Mercedes-Benz S-Class', vehicleColor: '車色：黑色', vehicleModel: '年份／型號：2020 / S 580', price: '850,000', deposit: '50,000', delivery: '2026-06-01', notes: '客戶要求加裝隔熱紙（型號 3M-V50）以及全車大美容，領牌當天需陪同確認證件。' },
    'ORD003': { name: '孫先生', phone: '0921-333-444', email: 'sun@example.com', payment: 'loan', plate: 'SUN-5678', vehicleTitle: '2022 BMW X5 xDrive40i', vehicleColor: '車色：深藍', vehicleModel: '年份／型號：2022 / X5 xDrive40i', price: '650,000', deposit: '65,000', delivery: '2026-05-20', notes: '' },
    'ORD004': { name: '張先生', phone: '0930-555-666', email: 'chang@example.com', payment: 'lease', plate: 'AUD-9999', vehicleTitle: '2023 Audi Q7 55 TFSI', vehicleColor: '車色：銀色', vehicleModel: '年份／型號：2023 / Q7 55 TFSI', price: '800,000', deposit: '80,000', delivery: '2026-05-18', notes: '' }
};

//   function openEditOrderModal(orderId) {
//     const d = orderData[orderId];
//     if (!d) return;
//     const paymentMap = { cash: '現金匯款', loan: '銀行貸款', lease: '企業租賃' };
//     document.getElementById('editOrderSubtitle').textContent = '訂單編號：' + orderId.replace('ORD', 'ORD-');
//     document.getElementById('editCustomerName').value  = d.name;
//     document.getElementById('editPhone').value         = d.phone;
//     document.getElementById('editEmail').value         = d.email;
//     document.getElementById('editPlateInput').value    = d.plate;
//     document.getElementById('editPrice').value         = d.price;
//     document.getElementById('editDeposit').value       = d.deposit;
//     document.getElementById('editDeliveryDate').value  = d.delivery;
//     document.getElementById('editNotes').value         = d.notes;
//     document.getElementById('editVehicleTitle').textContent  = d.vehicleTitle;
//     document.getElementById('editVehicleColor').textContent  = d.vehicleColor;
//     document.getElementById('editVehicleModel').textContent  = d.vehicleModel;
//     const sel = document.getElementById('editPayment');
//     for (let i = 0; i < sel.options.length; i++) {
//       sel.options[i].selected = (sel.options[i].value === d.payment);
//     }
//     const modal = document.getElementById('editOrderModal');
//     modal.classList.remove('hidden');
//     modal.classList.add('flex');
//   }

//   function closeEditOrderModal() {
//     const modal = document.getElementById('editOrderModal');
//     modal.classList.add('hidden');
//     modal.classList.remove('flex');
//   }

//   function editModalFillVehicle() {
//     const plate = document.getElementById('editPlateInput').value.trim();
//     if (!plate) return;
//     document.getElementById('editVehicleTitle').textContent = '2020 Mercedes-Benz S-Class';
//     document.getElementById('editVehicleColor').textContent = '車色：黑色';
//     document.getElementById('editVehicleModel').textContent = '年份／型號：2020 / S 580';
//   }

//   document.addEventListener('keydown', function(e) {
//     if (e.key === 'Escape') closeEditOrderModal();
//   });







//伊婷自己整理的js文件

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

        result.classList.remove("hidden");
        result.classList.add("flex");
    };

    //點擊編輯按鈕後帶入資料
    function openeditmodal(btn) {
        let editorderid = btn.getAttribute("data-order-id")

        if (editorderid) {
            let orderId = orderData[editorderid]

            document.getElementById("editCustomerName").value = orderId.name;
            document.getElementById("editPhone").value = orderId.phone;
            document.getElementById("editEmail").value = orderId.email;
            document.getElementById("editPayment").value = orderId.payment;
            document.getElementById("editPlateInput").value = orderId.plate;
            document.getElementById("editPrice").value = orderId.price;
            document.getElementById("editDeposit").value = orderId.deposit;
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
});


//新增、編輯modal，一鍵帶入預覽資訊
let customerCard = document.getElementById("orderModalCustomerCard");
let vehicleCard = document.getElementById("orderModalVehicleCard");

// 客戶預設狀態
customerCard.innerHTML = `
  <div class="text-center text-on-surface-variant py-4">
    <span class="material-symbols-outlined">person_search</span>
    <p>請輸入客戶姓名後點擊一鍵帶入</p>
  </div>
`;
// 車子預設狀態
vehicleCard.innerHTML = `
<div class="text-center text-on-surface-variant py-4">
    <span class="material-symbols-outlined">car_tag</span>
    <p>請輸入車牌號碼後點擊一鍵帶入</p>
  </div>
`
