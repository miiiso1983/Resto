<?php use App\Core\Helpers; ?>
<?php
$statusLabels = ['draft'=>'مسودة','approved'=>'معتمد','paid'=>'مدفوع'];
$statusColors = ['draft'=>'warning','approved'=>'info','paid'=>'success'];
$exportQuery = ['period' => $period];
if ($selected_employee) { $exportQuery['employee_id'] = $selected_employee; }
if (!empty($selected_department)) { $exportQuery['department'] = $selected_department; }
if ($selected_branch) { $exportQuery['branch_id'] = $selected_branch; }
if ($selected_status) { $exportQuery['status'] = $selected_status; }
$exportBase = http_build_query($exportQuery);
?>
<style>
.payroll-dashboard { display:grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap: 12px; margin-bottom: 16px; }
.payroll-card { background: #fff; border: 1px solid #e5e7eb; border-radius: 8px; padding: 14px; box-shadow: 0 1px 3px rgba(0,0,0,0.05); display: flex; flex-direction: column; gap: 4px; }
.payroll-card .value { font-size: 22px; font-weight: 700; }
.payroll-card .label { font-size: 12px; color: #6b7280; }
.payroll-card .meta { font-size: 11px; color: #9ca3af; margin-top: 4px; }
.payroll-card.total { border-top: 3px solid #3b82f6; }
.payroll-card.earnings { border-top: 3px solid #10b981; }
.payroll-card.deductions { border-top: 3px solid #f59e0b; }
.payroll-card.net { border-top: 3px solid #16a34a; }
.payroll-toolbar { display:flex; flex-wrap:wrap; gap:8px; align-items:center; margin:10px 0; }
.payroll-filterbar { display:flex; flex-wrap:wrap; gap:12px; align-items:end; background:#f8fafc; border:1px solid #e5e7eb; border-radius:8px; padding:12px; margin-bottom:10px; }
.payroll-filterbar .form-row { display:flex; flex-direction:column; gap:4px; margin:0; flex:1 1 160px; max-width:260px; min-width:0; }
.payroll-filterbar .form-row label { font-size:12px; color:#374151; white-space:nowrap; }
.payroll-filterbar select, .payroll-filterbar input { padding:6px 8px; border:1px solid #d1d5db; border-radius:6px; font-size:13px; width:100%; max-width:100%; box-sizing:border-box; min-width:0; }
.payroll-filterbar select { overflow:hidden; text-overflow:ellipsis; white-space:nowrap; }
.payroll-table-wrap { position:relative; overflow-x:auto; margin-top:12px; border:1px solid #e5e7eb; border-radius:8px; }
.payroll-table { font-size:13px; min-width:1400px; border-collapse: collapse; width:100%; }
.payroll-table th, .payroll-table td { padding:5px 7px; border:1px solid #e5e7eb; text-align:center; vertical-align:middle; white-space:nowrap; }
.payroll-table thead th { background:#f8fafc; font-weight:700; color:#374151; position: sticky; top:0; z-index:10; }
.payroll-table .group-header th { background:#e2e8f0; color:#1e293b; font-size:12px; font-weight:700; }
.payroll-table .sub-header th { background:#f1f5f9; font-size:11px; color:#475569; }
.payroll-table .sticky-col-1 { position: sticky; right: 0; background: #fff; z-index: 20; width: 42px; min-width: 42px; max-width: 42px; box-shadow: -2px 0 4px rgba(0,0,0,0.05); box-sizing: border-box; }
.payroll-table .sticky-col-2 { position: sticky; right: 42px; background: #fff; z-index: 20; width: 200px; min-width: 200px; max-width: 200px; box-shadow: -2px 0 4px rgba(0,0,0,0.05); box-sizing: border-box; }
.payroll-table thead th.sticky-col-1, .payroll-table thead th.sticky-col-2 { z-index: 30; background: #f8fafc; }
.payroll-table .group-header th.sticky-col-1, .payroll-table .group-header th.sticky-col-2 { background: #e2e8f0; }
.payroll-table .sub-header th.sticky-col-1, .payroll-table .sub-header th.sticky-col-2 { background: #f1f5f9; }
.payroll-table .col-advances { color:#dc2626; font-weight:700; background:#fff1f2; }
.payroll-table .col-net { color:#16a34a; font-weight:700; background:#f0fdf4; }
.payroll-table .col-earning { color:#15803d; }
.payroll-table .col-deduction { color:#b91c1c; }
.badge { padding:3px 8px; border-radius:999px; font-size:11px; display:inline-block; font-weight:600; }
.badge-warning { background:#fef3c7; color:#92400e; }
.badge-info { background:#dbeafe; color:#1e40af; }
.badge-success { background:#dcfce7; color:#166534; }
.adv-badge { background:#ffedd5; color:#9a3412; border:1px solid #fdba74; font-size:10px; padding:2px 6px; border-radius:999px; cursor:pointer; display:inline-flex; align-items:center; gap:4px; }
.adv-badge:hover { background:#fed7aa; }
.modal-overlay { display:none; position:fixed; top:0; left:0; width:100%; height:100%; background:rgba(0,0,0,0.5); z-index:1000; justify-content:center; align-items:center; }
.modal-content { background:#fff; border-radius:8px; width:92%; max-width:650px; max-height:86vh; overflow-y:auto; box-shadow:0 10px 25px rgba(0,0,0,0.2); }
.modal-header { display:flex; justify-content:space-between; align-items:center; padding:14px 16px; border-bottom:1px solid #e5e7eb; }
.modal-header h4 { margin:0; }
.modal-close { cursor:pointer; font-size:20px; color:#6b7280; }
.modal-body { padding:16px; }
.modal-body table { font-size:12px; width:100%; border-collapse:collapse; }
.modal-body th, .modal-body td { border:1px solid #e5e7eb; padding:6px; text-align:center; }
.modal-body th { background:#f8fafc; }
.text-muted { color:#6b7280; }
@media (max-width:768px) { .payroll-dashboard { grid-template-columns:1fr 1fr; } .payroll-filterbar { flex-direction:column; align-items:stretch; } .payroll-filterbar .form-row { width:100%; } .payroll-filterbar select, .payroll-filterbar input { width:100%; } }
</style>

<div class="card">
  <h3><i class="fa-solid fa-gear"></i> إدارة الرواتب</h3>
  <form method="get" action="/hr/payroll" class="payroll-filterbar">
    <div class="form-row">
      <label>الفترة</label>
      <input type="month" name="period" value="<?= Helpers::e($period) ?>">
    </div>
    <div class="form-row">
      <label>الموظف</label>
      <select name="employee_id"><option value="0">الكل</option><?php foreach ($employees as $e): ?><option value="<?= $e['id'] ?>" <?= $e['id'] == $selected_employee ? 'selected' : '' ?>><?= Helpers::e($e['full_name']) ?></option><?php endforeach; ?></select>
    </div>
    <div class="form-row">
      <label>القسم</label>
      <select name="department"><option value="">الكل</option><?php foreach ($departments as $d): ?><option value="<?= Helpers::e($d['name']) ?>" <?= $d['name'] === $selected_department ? 'selected' : '' ?>><?= Helpers::e($d['name']) ?></option><?php endforeach; ?></select>
    </div>
    <div class="form-row">
      <label>الفرع</label>
      <select name="branch_id"><option value="0">الكل</option><?php foreach ($branches as $b): ?><option value="<?= $b['id'] ?>" <?= $b['id'] == $selected_branch ? 'selected' : '' ?>><?= Helpers::e($b['name']) ?></option><?php endforeach; ?></select>
    </div>
    <div class="form-row">
      <label>الحالة</label>
      <select name="status">
        <option value="">الكل</option>
        <?php foreach ($statusLabels as $key => $label): ?>
        <option value="<?= $key ?>" <?= $selected_status === $key ? 'selected' : '' ?>><?= $label ?></option>
        <?php endforeach; ?>
      </select>
    </div>
    <button class="btn"><i class="fa-solid fa-filter"></i> عرض</button>
    <a href="/hr/payroll" class="btn btn-sm btn-secondary">إعادة ضبط</a>
  </form>
  <form method="post" action="/hr/payroll/generate" style="margin-top:10px">
    <input type="hidden" name="period" value="<?= Helpers::e($period) ?>">
    <button class="btn btn-success"><i class="fa-solid fa-gear"></i> توليد رواتب الفترة <?= Helpers::e($period) ?></button>
  </form>
  <div class="payroll-toolbar">
    <a href="/hr/payroll/allowances" class="btn btn-sm btn-secondary"><i class="fa-solid fa-sliders"></i> البدلات</a>
    <a href="/hr/payroll/insurance" class="btn btn-sm btn-secondary"><i class="fa-solid fa-shield-heart"></i> التأمينات</a>
    <a href="/hr/payroll/tips" class="btn btn-sm btn-secondary"><i class="fa-solid fa-coins"></i> التيبس</a>
    <a href="/hr/payroll/social-security" class="btn btn-sm btn-secondary"><i class="fa-solid fa-hand-holding-dollar"></i> الضمان</a>
    <a href="/hr/payroll/travel-tickets" class="btn btn-sm btn-secondary"><i class="fa-solid fa-plane"></i> تذاكر السفر</a>
    <a href="/hr/payroll/loadings" class="btn btn-sm btn-secondary"><i class="fa-solid fa-weight-hanging"></i> التحميلات</a>
    <a href="/hr/payroll/tax-brackets" class="btn btn-sm btn-secondary"><i class="fa-solid fa-bars"></i> شرائح الضريبة</a>
    <a href="/hr/payroll/messages?period=<?= urlencode($period) ?>" class="btn btn-sm btn-secondary"><i class="fa-solid fa-comment-sms"></i> رسائل</a>
    <a href="/hr/headcount?period=<?= urlencode($period) ?>" class="btn btn-sm btn-secondary"><i class="fa-solid fa-users-gear"></i> الأعداد</a>
    <a href="/hr/payroll/import" class="btn btn-sm btn-secondary"><i class="fa-solid fa-file-import"></i> استيراد</a>
  </div>
  <form method="post" action="/hr/payroll/absence-mode" class="form-inline" style="margin-top:10px">
    <input type="hidden" name="period" value="<?= Helpers::e($period) ?>">
    <div class="form-row"><label><i class="fa-solid fa-fingerprint"></i> احتساب الغياب</label>
      <select name="mode">
        <option value="attendance" <?= ($absence_mode ?? 'attendance') === 'attendance' ? 'selected' : '' ?>>تلقائي من البصمات والورديات والإجازات</option>
        <option value="alerts" <?= ($absence_mode ?? '') === 'alerts' ? 'selected' : '' ?>>من تنبيهات عدم البصمة</option>
      </select>
    </div>
    <button class="btn btn-sm">حفظ</button>
  </form>
  <p class="text-muted" style="margin-top:10px">
    <i class="fa-solid fa-circle-info"></i> توليد الراتب يحسب: الأساسي + الزيادات + البدلات + الإضافي + المكافآت + تذاكر السفر − الخصومات − الجزاءات − السلف − تأمين المستحقات − التأمينات − التحميلات − التيبس − الضمان الاجتماعي − التقريب − الغيابات − الضريبة.
    الغياب = أيام العمل المتوقعة (الوردية − العطل) − أيام الدوام الفعلية − الإجازات المعتمدة؛ الأجر اليومي = الأساسي ÷ 30.
    عند توليد راتب الشهر الجاري قبل انتهائه: يُحتسب الأساسي والغياب بشكل تناسبي (Pro-rata) من بداية الشهر وحتى تاريخ اليوم فقط؛ العمود الأول يعرض المستحق حتى اليوم وتحته الراتب الاسمي الكلي، وعمود الغياب يعرض أيام الغياب المسجلة من الأيام المتوقعة حتى اليوم.
  </p>
</div>

<div class="payroll-dashboard">
  <div class="payroll-card total">
    <span class="label">عدد الموظفين</span>
    <span class="value"><?= number_format($summary['count']) ?></span>
    <span class="meta">
      <span class="badge badge-warning"><?= $summary['draft'] ?> مسودة</span>
      <span class="badge badge-info"><?= $summary['approved'] ?> معتمد</span>
      <span class="badge badge-success"><?= $summary['paid'] ?> مدفوع</span>
    </span>
  </div>
  <div class="payroll-card earnings">
    <span class="label">إجمالي الاستحقاقات</span>
    <span class="value"><?= Helpers::money($summary['gross']) ?></span>
  </div>
  <div class="payroll-card deductions">
    <span class="label">إجمالي الاستقطاعات</span>
    <span class="value"><?= Helpers::money($summary['deductions']) ?></span>
    <?php if ($summary['advances'] > 0): ?><span class="meta">منها سلف: <?= Helpers::money($summary['advances']) ?></span><?php endif; ?>
  </div>
  <div class="payroll-card net">
    <span class="label">صافي المستحق للصرف</span>
    <span class="value"><?= Helpers::money($summary['net']) ?></span>
  </div>
</div>

<div class="card">
  <div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:10px;margin-bottom:10px">
    <h3>كشف رواتب <?= Helpers::e($period) ?></h3>
    <div class="payroll-toolbar">
      <?php if (\App\Core\Auth::can('payroll.approve')): ?>
      <form method="post" action="/hr/payroll/bulk-approve" id="bulk-approve-form" style="display:inline">
        <input type="hidden" name="period" value="<?= Helpers::e($period) ?>">
      </form>
      <button type="button" class="btn btn-sm btn-info" onclick="submitBulkApprove()">
        <i class="fa-solid fa-check-double"></i> اعتماد المحدد
      </button>
      <?php endif; ?>
      <a href="?<?= $exportBase ?>&format=bank" class="btn btn-sm btn-secondary"><i class="fa-solid fa-building-columns"></i> كشف بنك</a>
      <a href="?<?= $exportBase ?>&format=excel" class="btn btn-sm btn-secondary"><i class="fa-solid fa-file-excel"></i> Excel</a>
      <a href="?<?= $exportBase ?>&format=pdf" class="btn btn-sm btn-secondary"><i class="fa-solid fa-file-pdf"></i> PDF</a>
      <button type="button" class="btn btn-sm btn-secondary" onclick="window.print()"><i class="fa-solid fa-print"></i> طباعة</button>
    </div>
  </div>

  <div class="payroll-table-wrap">
    <table class="payroll-table">
      <thead>
        <tr class="group-header">
          <th rowspan="2" class="sticky-col-1"><input type="checkbox" id="select-all" title="اختيار الكل"></th>
          <th rowspan="2" class="sticky-col-2">الموظف</th>
          <th colspan="6">الاستحقاقات</th>
          <th colspan="10">الاستقطاعات</th>
          <th rowspan="2" class="col-net">صافي</th>
          <th rowspan="2">الحالة</th>
          <th rowspan="2">إجراءات</th>
        </tr>
        <tr class="sub-header">
          <th>أساسي (مستحق / اسمي)</th><th>زيادات</th><th>بدلات</th><th>إضافي</th><th>مكافآت</th><th>تذاكر</th>
          <th>الغياب/المتوقع</th><th>خصومات</th><th>ضريبة</th><th class="col-advances">سلف</th><th>تأمين مستحقات</th><th>تأمينات</th><th>تحميلات</th><th>تيبس</th><th>ضمان</th><th>تقريب</th>
        </tr>
      </thead>
      <tbody>
        <?php
        $totalNet = 0; $totalSecurity = 0; $totalInsurance = 0; $totalRounding = 0;
        $totalTravelTickets = 0; $totalLoadings = 0; $totalTips = 0; $totalSocialSecurity = 0;
        $totalAbsence = 0; $totalAdvances = 0;
        foreach ($payrolls as $p):
            $totalNet += (float)$p['net_salary']; $totalSecurity += (float)($p['security_deposit'] ?? 0);
            $totalInsurance += (float)($p['insurance'] ?? 0); $totalRounding += (float)($p['rounding_adjustment'] ?? 0);
            $totalTravelTickets += (float)($p['travel_tickets'] ?? 0); $totalLoadings += (float)($p['loadings'] ?? 0);
            $totalTips += (float)($p['tips'] ?? 0); $totalSocialSecurity += (float)($p['social_security'] ?? 0);
            $totalAbsence += (float)($p['absence_deduction'] ?? 0); $totalAdvances += (float)$p['advances'];
        ?>
        <tr>
          <td class="sticky-col-1">
            <?php if ($p['status'] === 'draft' && \App\Core\Auth::can('payroll.approve')): ?>
            <input type="checkbox" name="payroll_ids[]" value="<?= (int)$p['id'] ?>" class="payroll-check">
            <?php endif; ?>
          </td>
          <td class="sticky-col-2" style="text-align:right">
            <div style="font-weight:700"><?= Helpers::e($p['full_name']) ?></div>
            <div style="font-size:11px;color:#6b7280">
              <?= Helpers::e($p['emp_code'] ?? '-') ?>
              <?php if (!empty($p['department'])): ?> · <?= Helpers::e($p['department']) ?><?php endif; ?>
              <?php if (!empty($p['branch_name'])): ?> · <?= Helpers::e($p['branch_name']) ?><?php endif; ?>
            </div>
          </td>
          <td class="col-earning">
            <?php $fullBase = (float)($p['full_base_salary'] ?? $p['base_salary']); ?>
            <?= Helpers::money($p['base_salary']) ?>
            <?php if (abs($fullBase - (float)$p['base_salary']) > 0.01): ?>
            <br><small class="text-muted" title="الراتب الاسمي الكلي">(من <?= Helpers::money($fullBase) ?>)</small>
            <?php endif; ?>
          </td>
          <td class="col-earning">+<?= Helpers::money($p['raises']) ?></td>
          <td class="col-earning">+<?= Helpers::money($p['allowances'] ?? 0) ?></td>
          <td class="col-earning">+<?= Helpers::money($p['overtime'] ?? 0) ?></td>
          <td class="col-earning">+<?= Helpers::money($p['bonuses']) ?></td>
          <td class="col-earning">+<?= Helpers::money($p['travel_tickets'] ?? 0) ?></td>
          <td title="غياب <?= (int)($p['absence_days'] ?? 0) ?> من أصل <?= (int)($p['expected_days'] ?? 0) ?> يوم دوام متوقع حتى تاريخه · دوام فعلي <?= (int)($p['working_days'] ?? 0) ?> · إجازات <?= (int)($p['leave_days'] ?? 0) ?> · بدون راتب <?= (int)($p['unpaid_leave_days'] ?? 0) ?>">
            <span class="col-deduction"><?= (int)($p['absence_days'] ?? 0) ?></span> /
            <span><?= (int)($p['expected_days'] ?? 0) ?></span>
            <?php if ((float)($p['absence_deduction'] ?? 0) > 0): ?><br><small class="col-deduction">−<?= Helpers::money($p['absence_deduction']) ?></small><?php endif; ?>
          </td>
          <td class="col-deduction">−<?= Helpers::money($p['deductions']) ?></td>
          <td class="col-deduction">−<?= Helpers::money($p['tax_amount'] ?? 0) ?></td>
          <td class="col-advances">
            <?php if ((float)$p['advances'] > 0 && !empty($advancesByEmployee[(int)$p['employee_id']])): ?>
              <span class="adv-badge" onclick="showAdvances(<?= (int)$p['employee_id'] ?>, '<?= Helpers::e($p['full_name']) ?>')">
                −<?= Helpers::money($p['advances']) ?> <i class="fa-solid fa-circle-info"></i>
              </span>
            <?php elseif ((float)$p['advances'] > 0): ?>
              −<?= Helpers::money($p['advances']) ?>
            <?php else: ?>
              —
            <?php endif; ?>
          </td>
          <td class="col-deduction">−<?= Helpers::money($p['security_deposit'] ?? 0) ?></td>
          <td class="col-deduction">−<?= Helpers::money($p['insurance'] ?? 0) ?></td>
          <td class="col-deduction">−<?= Helpers::money($p['loadings'] ?? 0) ?></td>
          <td class="col-deduction">−<?= Helpers::money($p['tips'] ?? 0) ?></td>
          <td class="col-deduction">−<?= Helpers::money($p['social_security'] ?? 0) ?></td>
          <td><?= Helpers::money($p['rounding_adjustment'] ?? 0) ?></td>
          <td class="col-net"><?= Helpers::money($p['net_salary']) ?></td>
          <td><span class="badge badge-<?= $statusColors[$p['status']] ?? 'warning' ?>"><?= $statusLabels[$p['status']] ?></span></td>
          <td>
            <a href="/hr/payroll/<?= $p['id'] ?>/slip" class="btn btn-sm">ورقة</a>
            <?php if ($p['status'] === 'draft' && \App\Core\Auth::can('payroll.approve')): ?>
            <form method="post" action="/hr/payroll/<?= $p['id'] ?>/approve" style="display:inline">
              <button class="btn btn-sm btn-info">اعتماد</button>
            </form>
            <?php endif; ?>
            <?php if ($p['status'] !== 'draft' && $p['status'] !== 'paid' && \App\Core\Auth::can('payroll.overtime')): ?>
            <button class="btn btn-sm btn-secondary" onclick="document.getElementById('ot-<?= $p['id'] ?>').style.display='block'">+ إضافي</button>
            <?php endif; ?>
            <?php if ($p['status'] === 'approved' && \App\Core\Auth::can('payroll.manage')): ?>
            <form method="post" action="/hr/payroll/<?= $p['id'] ?>/pay" style="display:inline">
              <button class="btn btn-sm btn-success">صرف</button>
            </form>
            <?php endif; ?>
            <div id="ot-<?= $p['id'] ?>" style="display:none;margin-top:8px">
              <form method="post" action="/hr/payroll/<?= $p['id'] ?>/overtime" class="form-inline">
                <input type="number" name="hours" step="0.01" placeholder="ساعات" required>
                <input type="number" name="hourly_rate" step="0.01" placeholder="سعر الساعة" required>
                <input type="number" name="multiplier" step="0.01" value="1.0" placeholder="مضاعف" required>
                <input name="notes" placeholder="ملاحظات">
                <button class="btn btn-sm">حفظ</button>
              </form>
            </div>
          </td>
        </tr>
        <?php endforeach; ?>
        <?php if ($payrolls): ?>
        <tr style="font-weight:bold; background:#f8fafc;">
          <td class="sticky-col-1"></td>
          <td class="sticky-col-2">الإجمالي</td>
          <td colspan="6"></td>
          <td class="col-deduction"><?= Helpers::money($totalAbsence) ?></td>
          <td colspan="2"></td>
          <td class="col-advances"><?= Helpers::money($totalAdvances) ?></td>
          <td><?= Helpers::money($totalSecurity) ?></td>
          <td><?= Helpers::money($totalInsurance) ?></td>
          <td><?= Helpers::money($totalLoadings) ?></td>
          <td><?= Helpers::money($totalTips) ?></td>
          <td><?= Helpers::money($totalSocialSecurity) ?></td>
          <td><?= Helpers::money($totalRounding) ?></td>
          <td class="col-net"><?= Helpers::money($totalNet) ?></td>
          <td colspan="2"></td>
        </tr>
        <?php else: ?>
        <tr><td colspan="21">لم تولَّد رواتب لهذه الفترة بعد</td></tr>
        <?php endif; ?>
      </tbody>
    </table>
  </div>
</div>

<div id="advanceModal" class="modal-overlay" onclick="if(event.target.id === 'advanceModal') closeAdvances()">
  <div class="modal-content">
    <div class="modal-header">
      <h4 id="advTitle">تفاصيل السلف</h4>
      <span class="modal-close" onclick="closeAdvances()">&times;</span>
    </div>
    <div class="modal-body" id="advBody"></div>
  </div>
</div>

<script>
var advancesData = <?= json_encode($advancesByEmployee, JSON_HEX_TAG | JSON_UNESCAPED_UNICODE) ?>;
function formatMoney(v) {
    return parseFloat(v).toLocaleString('en-US', {minimumFractionDigits:2, maximumFractionDigits:2});
}
function showAdvances(empId, name) {
    var rows = advancesData[empId] || [];
    var html = '<table><thead><tr><th>السلفة</th><th>النوع</th><th>القسط</th><th>إجمالي السلفة</th><th>طريقة الصرف</th><th>تاريخ الصرف</th><th>الحساب/البنك</th><th>الحالة</th></tr></thead><tbody>';
    var total = 0;
    rows.forEach(function(r) {
        total += parseFloat(r.amount);
        var method = r.payment_method === 'bank' ? 'بنك' : (r.payment_method === 'cash' ? 'نقد' : '-');
        var bank = r.bank_account_name ? r.bank_account_name : (r.payment_method === 'cash' ? 'صندوق' : '-');
        var status = r.schedule_status === 'paid' ? '<span class="badge badge-success">مسدد</span>' : '<span class="badge badge-warning">مستحق</span>';
        html += '<tr><td>#' + r.advance_id + '</td><td>' + (r.advance_type === 'short' ? 'قصيرة' : 'طويلة') + '</td><td>' + formatMoney(r.amount) + '</td><td>' + formatMoney(r.advance_amount) + '</td><td>' + method + '</td><td>' + (r.paid_at ? r.paid_at.split(' ')[0] : '-') + '</td><td>' + bank + '</td><td>' + status + '</td></tr>';
    });
    html += '</tbody><tfoot><tr style="font-weight:bold"><td colspan="2">الإجمالي</td><td>' + formatMoney(total) + '</td><td colspan="5"></td></tr></tfoot></table>';
    document.getElementById('advBody').innerHTML = html;
    document.getElementById('advTitle').textContent = 'تفاصيل السلف - ' + name;
    document.getElementById('advanceModal').style.display = 'flex';
}
function closeAdvances() { document.getElementById('advanceModal').style.display = 'none'; }
function submitBulkApprove() {
    var form = document.getElementById('bulk-approve-form');
    if (!form) { alert('لا يوجد نموذج للاعتماد'); return; }
    form.querySelectorAll('input[name="payroll_ids[]"]').forEach(function(i) { i.remove(); });
    var checked = document.querySelectorAll('.payroll-check:checked');
    if (!checked.length) { alert('اختر راتباً واحداً على الأقل'); return; }
    checked.forEach(function(cb) {
        var input = document.createElement('input');
        input.type = 'hidden'; input.name = 'payroll_ids[]'; input.value = cb.value;
        form.appendChild(input);
    });
    form.submit();
}
document.addEventListener('DOMContentLoaded', function() {
    var selectAll = document.getElementById('select-all');
    var checkboxes = document.querySelectorAll('.payroll-check');
    if (selectAll) {
        selectAll.addEventListener('change', function() {
            checkboxes.forEach(function(cb) { cb.checked = selectAll.checked; });
        });
    }
});
</script>
