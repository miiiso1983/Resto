<?php use App\Core\Helpers; ?>
<?php
$types = [
    'payroll'=>'تقرير الرواتب','bonuses'=>'تقرير المكافآت','deductions'=>'تقرير الخصومات','raises'=>'تقرير الزيادات','penalties'=>'تقرير الجزاءات',
    'advances'=>'تقرير السلف','long_advances'=>'تقرير السلف طويلة الأجل','attendance'=>'تقرير الحضور','delays'=>'تقرير التأخير','absences'=>'تقرير الغياب',
    'overtime'=>'تقرير العمل الإضافي','leaves'=>'تقرير الإجازات','exits'=>'تقرير الأذونات','evaluations'=>'تقرير التقييمات','location'=>'تقرير مراقبة المواقع',
    'monthly_performance'=>'تقرير الأداء الشهري للمندوبين/الموظفين','achievement'=>'تقرير الإنجاز','regularity'=>'تقرير الانتظام','payroll_summary'=>'ملخص الرواتب الشهري','custom'=>'تقارير مخصصة'
];
$statusLabels = ['draft'=>'مسودة','approved'=>'معتمد','paid'=>'مدفوع','pending'=>'معلّق','manager_approved'=>'موافقة مدير','fully_approved'=>'معتمد نهائياً','rejected'=>'مرفوض','settled'=>'مغلقة','active'=>'نشط','expired'=>'منتهي','terminated'=>'منتهي الخدمة','resigned'=>'مستقيل'];
$adjustLabels = ['bonus'=>'مكافأة','deduction'=>'خصم','raise'=>'زيادة','penalty'=>'جزاء'];
$leaveLabels = ['annual'=>'سنوية','sick'=>'مرضية','unpaid'=>'بدون راتب','emergency'=>'طارئة','hourly'=>'ساعية','n/a'=>'غير محدد'];
$requestLabels = ['leave'=>'إجازة','exit'=>'إذن خروج','delay'=>'تأخير','work_resumption'=>'مباشرة عمل'];
$evalLabels = ['monthly'=>'شهري','quarterly'=>'ربع سنوي','half_yearly'=>'نصف سنوي','annual'=>'سنوي'];
$moneyCols = $report['money'] ?? [];
$columns = $report['columns'] ?? [];
$rows = $report['rows'] ?? [];
$f = $filters;
?>
<div class="card">
  <h3><i class="fa-solid fa-chart-column"></i> <?= Helpers::e($report['title']) ?></h3>
  <form method="get" action="/hr/reports" class="form-inline" style="flex-wrap:wrap">
    <div class="form-row"><label>التقرير</label>
      <select name="type"><?php foreach ($types as $k => $v): ?><option value="<?= $k ?>" <?= $k === $type ? 'selected' : '' ?>><?= $v ?></option><?php endforeach; ?></select>
    </div>
    <div class="form-row"><label>الفترة</label><input type="text" name="period" value="<?= Helpers::e($f['period']) ?>" placeholder="YYYY-MM"></div>
    <div class="form-row"><label>من</label><input type="date" name="date_from" value="<?= Helpers::e($f['date_from']) ?>"></div>
    <div class="form-row"><label>إلى</label><input type="date" name="date_to" value="<?= Helpers::e($f['date_to']) ?>"></div>
    <div class="form-row"><label>الموظف</label>
      <select name="employee_id"><option value="0">الكل</option><?php foreach ($employees as $e): ?><option value="<?= $e['id'] ?>" <?= $e['id'] == $f['employee_id'] ? 'selected' : '' ?>><?= Helpers::e($e['full_name']) ?></option><?php endforeach; ?></select>
    </div>
    <div class="form-row"><label>الفرع</label>
      <select name="branch_id"><option value="0">الكل</option><?php foreach ($branches as $b): ?><option value="<?= $b['id'] ?>" <?= $b['id'] == $f['branch_id'] ? 'selected' : '' ?>><?= Helpers::e($b['name']) ?></option><?php endforeach; ?></select>
    </div>
    <div class="form-row"><label>القسم</label>
      <select name="department_id"><option value="0">الكل</option><?php foreach ($departments as $d): ?><option value="<?= $d['id'] ?>" <?= $d['id'] == $f['department_id'] ? 'selected' : '' ?>><?= Helpers::e($d['name']) ?></option><?php endforeach; ?></select>
    </div>
    <div class="form-row"><label>الحالة</label><input type="text" name="status" value="<?= Helpers::e($f['status']) ?>" placeholder="approved/pending..."></div>
    <button class="btn">عرض</button>
  </form>
</div>

<?php if ($rows): ?>
<div class="card">
  <div style="display:flex;gap:10px;margin-bottom:10px">
    <a href="/hr/reports/export?<?= http_build_query(array_merge($f, ['type'=>$type,'format'=>'excel'])) ?>" class="btn btn-sm btn-success">Excel</a>
    <a href="/hr/reports/export?<?= http_build_query(array_merge($f, ['type'=>$type,'format'=>'pdf'])) ?>" class="btn btn-sm btn-danger">PDF</a>
    <button onclick="window.print()" class="btn btn-sm btn-light">طباعة</button>
  </div>
  <table>
    <tr><?php foreach ($report['headers'] as $h): ?><th><?= Helpers::e($h) ?></th><?php endforeach; ?></tr>
    <?php foreach ($rows as $r): ?>
    <tr>
      <?php foreach ($columns as $key): ?>
      <?php $val = $r[$key] ?? ''; ?>
      <td>
        <?php if ($key === 'status' && $val): ?><span class="badge badge-<?= $val==='approved'||$val==='paid'||$val==='settled'||$val==='active'||$val==='fully_approved'?'success':($val==='rejected'?'danger':'warning') ?>"><?= $statusLabels[$val] ?? $val ?></span>
        <?php elseif ($key === 'adjustment_type'): ?><?= $adjustLabels[$val] ?? $val ?>
        <?php elseif ($key === 'leave_type'): ?><?= $leaveLabels[$val] ?? $val ?>
        <?php elseif ($key === 'request_type'): ?><?= $requestLabels[$val] ?? $val ?>
        <?php elseif ($key === 'biometric_match'): ?><?= $val ? 'نعم' : 'لا' ?>
        <?php elseif ($key === 'delay_hours' && is_numeric($val)): ?><?= floor($val) . ':' . str_pad((string)(round(($val - floor($val)) * 60)), 2, '0', STR_PAD_LEFT) ?>
        <?php elseif ($key === 'evaluation_type'): ?><?= $evalLabels[$val] ?? $val ?>
        <?php elseif ($key === 'advance_type'): ?><?= $val === 'short' ? 'قصيرة' : ($val === 'long' ? 'طويلة' : $val) ?>
        <?php elseif ($key === 'check_type'): ?><?= $val === 'in' ? 'دخول' : 'خروج' ?>
        <?php elseif ($key === 'within_geofence'): ?><?= $val ? 'نعم' : 'لا' ?>
        <?php elseif ($key === 'photo' && $val): ?><a href="/<?= Helpers::e($val) ?>" target="_blank">صورة</a>
        <?php elseif (in_array($key, $moneyCols, true)): ?><?= Helpers::money($val) ?>
        <?php elseif ($key === 'check_in' || $key === 'check_out'): ?><?= nl2br(Helpers::e((string)$val), false) ?>
        <?php else: ?><?= Helpers::e((string)$val) ?><?php endif; ?>
      </td>
      <?php endforeach; ?>
    </tr>
    <?php endforeach; ?>
  </table>
</div>
<?php else: ?>
<div class="card"><p>لا توجد بيانات للفلاتر المحددة.</p></div>
<?php endif; ?>
