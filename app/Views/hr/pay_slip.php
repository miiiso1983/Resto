<?php use App\Core\Helpers; ?>
<?php $statusLabels = ['draft'=>'مسودة','approved'=>'معتمد','paid'=>'مدفوع']; ?>
<div class="pay-slip card">
  <div style="text-align:center;border-bottom:2px solid #1F4E78;padding-bottom:15px;margin-bottom:20px">
    <h2>ورقة دفع الراتب</h2>
    <p>الفترة: <strong><?= Helpers::e($payroll['period']) ?></strong></p>
  </div>
  <div class="employee-info" style="margin-bottom:20px">
    <p><strong>الموظف:</strong> <?= Helpers::e($payroll['full_name']) ?> (<?= Helpers::e($payroll['emp_code']) ?>)</p>
    <p><strong>القسم:</strong> <?= Helpers::e($payroll['department'] ?? '-') ?> — <strong>المنصب:</strong> <?= Helpers::e($payroll['position'] ?? '-') ?></p>
  </div>

  <h3 style="border-bottom:1px solid #ddd;padding-bottom:8px">الاستحقاقات</h3>
  <table>
    <tr><th>البند</th><th>المبلغ</th></tr>
    <tr><td>الراتب الأساسي</td><td><?= Helpers::money($payroll['base_salary']) ?></td></tr>
    <?php if ($payroll['raises'] > 0): ?><tr><td>الزيادات</td><td style="color:#16a34a">+<?= Helpers::money($payroll['raises']) ?></td></tr><?php endif; ?>
    <?php foreach ($allowances as $a): ?>
    <tr><td>بدل <?= Helpers::e($a['allowance_type']) ?></td><td style="color:#16a34a">+<?= Helpers::money($a['amount']) ?></td></tr>
    <?php endforeach; ?>
    <?php if ($payroll['bonuses'] > 0): ?><tr><td>المكافآت</td><td style="color:#16a34a">+<?= Helpers::money($payroll['bonuses']) ?></td></tr><?php endif; ?>
    <?php if (($payroll['travel_tickets'] ?? 0) > 0): ?><tr><td>تذاكر سفر</td><td style="color:#16a34a">+<?= Helpers::money($payroll['travel_tickets']) ?></td></tr><?php endif; ?>
    <?php foreach ($overtime as $o): ?>
    <tr><td>إضافي <?= $o['hours'] ?> ساعة × <?= $o['multiplier'] ?></td><td style="color:#16a34a">+<?= Helpers::money($o['amount']) ?></td></tr>
    <?php endforeach; ?>
    <tr style="font-weight:bold;background:#f0fdf4"><td>إجمالي الاستحقاقات</td><td><?= Helpers::money($payroll['total_earnings']) ?></td></tr>
  </table>

  <h3 style="border-bottom:1px solid #ddd;padding-bottom:8px;margin-top:20px">الاستقطاعات</h3>
  <table>
    <tr><th>البند</th><th>المبلغ</th></tr>
    <?php if ($payroll['deductions'] > 0): ?><tr><td>الخصومات</td><td style="color:#dc2626">−<?= Helpers::money($payroll['deductions']) ?></td></tr><?php endif; ?>
    <?php if ($payroll['penalties'] > 0): ?><tr><td>الجزاءات</td><td style="color:#dc2626">−<?= Helpers::money($payroll['penalties']) ?></td></tr><?php endif; ?>
    <?php if ($payroll['advances'] > 0): ?><tr><td>أقساط السلف</td><td style="color:#dc2626">−<?= Helpers::money($payroll['advances']) ?></td></tr><?php endif; ?>
    <?php if (($payroll['security_deposit'] ?? 0) > 0): ?><tr><td>تأمين المستحقات</td><td style="color:#dc2626">−<?= Helpers::money($payroll['security_deposit']) ?></td></tr><?php endif; ?>
    <?php if (($payroll['insurance'] ?? 0) > 0): ?><tr><td>التأمينات الشهرية</td><td style="color:#dc2626">−<?= Helpers::money($payroll['insurance']) ?></td></tr><?php endif; ?>
    <?php if (($payroll['loadings'] ?? 0) > 0): ?><tr><td>التحميلات الشهرية</td><td style="color:#dc2626">−<?= Helpers::money($payroll['loadings']) ?></td></tr><?php endif; ?>
    <?php if (($payroll['tips'] ?? 0) > 0): ?><tr><td>التيبس</td><td style="color:#dc2626">−<?= Helpers::money($payroll['tips']) ?></td></tr><?php endif; ?>
    <?php if (($payroll['social_security'] ?? 0) > 0): ?><tr><td>الضمان الاجتماعي</td><td style="color:#dc2626">−<?= Helpers::money($payroll['social_security']) ?></td></tr><?php endif; ?>
    <?php if (($payroll['rounding_adjustment'] ?? 0) != 0): ?><tr><td>فرق التقريب</td><td><?= Helpers::money($payroll['rounding_adjustment']) ?></td></tr><?php endif; ?>
    <?php if ($payroll['absence_deduction'] > 0): ?><tr><td>غيابات (<?= (int)$payroll['absence_days'] ?> يوم<?= ((int)($payroll['unpaid_leave_days'] ?? 0) > 0) ? '، منها ' . (int)$payroll['unpaid_leave_days'] . ' إجازة بدون راتب' : '' ?>)</td><td style="color:#dc2626">−<?= Helpers::money($payroll['absence_deduction']) ?></td></tr><?php endif; ?>
    <?php if ($payroll['tax_amount'] > 0): ?><tr><td>الضريبة</td><td style="color:#dc2626">−<?= Helpers::money($payroll['tax_amount']) ?></td></tr><?php endif; ?>
    <tr style="font-weight:bold;background:#fef2f2"><td>إجمالي الاستقطاعات</td><td><?= Helpers::money($payroll['total_deductions']) ?></td></tr>
  </table>

  <table style="margin-top:20px">
    <tr style="font-weight:bold;font-size:1.2em;background:#f3f4f6"><td>صافي الراتب</td><td><?= Helpers::money($payroll['net_salary']) ?></td></tr>
  </table>

  <?php if ((int)($payroll['expected_days'] ?? 0) > 0 || (int)($payroll['working_days'] ?? 0) > 0): ?>
  <h3 style="border-bottom:1px solid #ddd;padding-bottom:8px;margin-top:20px">ملخص الحضور</h3>
  <table>
    <tr><th>أيام العمل المتوقعة</th><th>أيام الدوام</th><th>الإجازات المعتمدة</th><th>إجازة بدون راتب</th><th>أيام الغياب</th></tr>
    <tr>
      <td><?= (int)($payroll['expected_days'] ?? 0) ?></td>
      <td style="color:#16a34a"><?= (int)($payroll['working_days'] ?? 0) ?></td>
      <td><?= (int)($payroll['leave_days'] ?? 0) ?></td>
      <td><?= (int)($payroll['unpaid_leave_days'] ?? 0) ?></td>
      <td style="color:#dc2626"><?= (int)($payroll['absence_days'] ?? 0) ?></td>
    </tr>
  </table>
  <?php endif; ?>

  <p style="margin-top:20px"><strong>الحالة:</strong> <?= $statusLabels[$payroll['status']] ?? $payroll['status'] ?></p>
  <div class="no-print" style="margin-top:20px;text-align:center">
    <a href="?format=pdf" class="btn">PDF</a>
    <button class="btn" onclick="window.print()">طباعة</button>
  </div>
</div>
<style>
@media print { .no-print { display:none; } body { background:#fff; } .pay-slip { box-shadow:none; border:none; } }
</style>
