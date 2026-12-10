<?php use App\Core\Helpers; ?>
<?php $entityLabels = ['purchase_request'=>'طلب شراء','leave_request'=>'إجازة','expense'=>'مصروف',
      'salary_advance'=>'سلفة','salary_adjustment'=>'تعديل راتب','stock_transfer'=>'مناقلة مخزنية','quotation'=>'عرض سعر']; ?>
<div class="card">
  <h3>طلبات بانتظار قرار</h3>
  <table>
    <tr><th>#</th><th>النوع</th><th>المبلغ</th><th>مقدم الطلب</th><th>المستوى</th><th>التاريخ</th><th>القرار</th></tr>
    <?php foreach ($pending as $p): ?>
    <tr>
      <td><?= $p['request_no'] ?? ('#' . $p['id']) ?></td>
      <td>
        <?php if ($p['source'] === 'workflow'): ?>
          <?= Helpers::e($p['entity_type']) ?> <small>(<?= Helpers::e($p['title'] ?? '') ?>)</small>
        <?php else: ?>
          <?= $entityLabels[$p['entity_type']] ?? $p['entity_type'] ?> #<?= $p['entity_id'] ?>
        <?php endif; ?>
      </td>
      <td><?= Helpers::money($p['amount'] ?? 0) ?></td>
      <td><?= Helpers::e($p['requester'] ?? '-') ?></td>
      <td><?= $p['source'] === 'workflow' ? Helpers::e($p['step_title'] ?? '') : ('المستوى ' . $p['current_step']) ?></td>
      <td><?= date('m/d H:i', strtotime($p['created_at'])) ?></td>
      <td>
        <?php if ($p['source'] === 'workflow'): ?>
        <a href="/workflows/requests/<?= $p['id'] ?>" class="btn btn-sm btn-secondary"><i class="fa-solid fa-eye"></i> عرض</a>
        <form method="post" action="/workflows/requests/<?= $p['id'] ?>/decide" class="form-inline" style="display:inline-flex">
          <input name="notes" placeholder="ملاحظات">
          <button name="decision" value="approved" class="btn btn-sm btn-success"><i class="fa-solid fa-check"></i> موافقة</button>
          <button name="decision" value="rejected" class="btn btn-sm btn-danger"><i class="fa-solid fa-xmark"></i> رفض</button>
        </form>
        <?php else: ?>
        <a href="/approvals/<?= $p['id'] ?>" class="btn btn-sm btn-secondary"><i class="fa-solid fa-eye"></i> عرض</a>
        <form method="post" action="/approvals/<?= $p['id'] ?>/decide" class="form-inline" style="display:inline-flex">
          <input name="notes" placeholder="ملاحظات">
          <button name="decision" value="approved" class="btn btn-sm btn-success"><i class="fa-solid fa-check"></i> موافقة</button>
          <button name="decision" value="rejected" class="btn btn-sm btn-danger"><i class="fa-solid fa-xmark"></i> رفض</button>
        </form>
        <?php endif; ?>
      </td>
    </tr>
    <?php endforeach; ?>
    <?php if (!$pending): ?><tr><td colspan="7"><i class="fa-solid fa-check-double"></i> لا توجد طلبات بانتظارك</td></tr><?php endif; ?>
  </table>
</div>

<div class="card">
  <h3>سجل القرارات السابقة</h3>
  <table>
    <tr><th>#</th><th>النوع</th><th>المبلغ</th><th>مقدم الطلب</th><th>النتيجة</th><th>التاريخ</th><th>إجراء</th></tr>
    <?php foreach ($history as $h): ?>
    <tr>
      <td><?= $h['id'] ?></td>
      <td><?= $entityLabels[$h['entity_type']] ?? $h['entity_type'] ?> #<?= $h['entity_id'] ?></td>
      <td><?= Helpers::money($h['amount']) ?></td>
      <td><?= Helpers::e($h['requester'] ?? '-') ?></td>
      <td><span class="badge badge-<?= $h['status'] === 'approved' ? 'success' : 'danger' ?>">
        <?= $h['status'] === 'approved' ? 'موافَق' : 'مرفوض' ?></span></td>
      <td><?= date('m/d H:i', strtotime($h['created_at'])) ?></td>
      <td><a href="/approvals/<?= $h['id'] ?>" class="btn btn-sm btn-secondary">عرض</a></td>
    </tr>
    <?php endforeach; ?>
    <?php if (!$history): ?><tr><td colspan="7">لا يوجد سجل بعد</td></tr><?php endif; ?>
  </table>
</div>
