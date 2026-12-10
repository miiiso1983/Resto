<?php use App\Core\Helpers; ?>
<div class="card">
  <h3><i class="fa-solid fa-briefcase"></i> الوظائف</h3>
  <div style="display:flex;gap:10px;flex-wrap:wrap;align-items:center">
    <a href="/hr/employees" class="btn btn-sm btn-secondary">← الموظفون</a>
    <a href="/hr/jobs/export?format=excel" class="btn btn-sm btn-primary"><i class="fa-solid fa-file-excel"></i> Excel</a>
    <a href="/hr/jobs/export?format=pdf" class="btn btn-sm btn-danger"><i class="fa-solid fa-file-pdf"></i> PDF</a>
  </div>
</div>

<div class="card" style="margin-top:16px">
  <h4>إضافة وظيفة</h4>
  <form method="post" action="/hr/jobs" class="form-inline">
    <div class="form-row"><label>المسمى الوظيفي</label><input name="title" required></div>
    <div class="form-row"><label>القسم</label>
      <select name="department_id">
        <option value="">—</option>
        <?php foreach ($departments as $d): ?>
        <option value="<?= $d['id'] ?>"><?= Helpers::e($d['name']) ?></option>
        <?php endforeach; ?>
      </select>
    </div>
    <div class="form-row"><label>الدور/الصلاحية</label>
      <select name="role_id">
        <option value="">—</option>
        <?php foreach ($roles as $r): ?>
        <option value="<?= $r['id'] ?>"><?= Helpers::e($r['name']) ?> (مستوى <?= $r['level'] ?>)</option>
        <?php endforeach; ?>
      </select>
    </div>
    <div class="form-row"><label>الرمز</label><input name="code"></div>
    <button class="btn btn-success">إضافة</button>
  </form>
</div>

<div class="card" style="margin-top:16px">
  <h4><i class="fa-solid fa-file-excel"></i> استيراد من Excel</h4>
  <p style="font-size:13px;color:#6b7280">
    يتوقع الملف عمود <strong>القسم</strong> ثم أعمدة الوظائف الخاصة به.
    <a href="/hr/jobs/template" class="btn btn-sm btn-secondary">تحميل نموذج Excel</a>
  </p>
  <form method="post" action="/hr/jobs/import" enctype="multipart/form-data" class="form-inline">
    <div class="form-row"><label>ملف Excel</label><input type="file" name="import_file" accept=".xlsx,.xls,.csv" required></div>
    <button class="btn btn-success">استيراد</button>
  </form>
</div>

<div class="card" style="margin-top:16px">
  <h4>الوظائف</h4>
  <div style="overflow:auto">
    <table>
      <tr><th>#</th><th>المسمى الوظيفي</th><th>القسم</th><th>الدور</th><th>الرمز</th><th>الحالة</th><th>حفظ</th><th>حذف</th></tr>
      <?php foreach ($jobs as $j): ?>
      <tr>
        <td><?= $j['id'] ?></td>
        <td><input name="title" form="job-form-<?= $j['id'] ?>" value="<?= Helpers::e($j['title']) ?>" required></td>
        <td>
          <select name="department_id" form="job-form-<?= $j['id'] ?>">
            <option value="">—</option>
            <?php foreach ($departments as $d): ?>
            <option value="<?= $d['id'] ?>" <?= ((int)($j['department_id'] ?? 0) === (int)$d['id']) ? 'selected' : '' ?>><?= Helpers::e($d['name']) ?></option>
            <?php endforeach; ?>
          </select>
        </td>
        <td>
          <select name="role_id" form="job-form-<?= $j['id'] ?>">
            <option value="">—</option>
            <?php foreach ($roles as $r): ?>
            <option value="<?= $r['id'] ?>" <?= ((int)($j['role_id'] ?? 0) === (int)$r['id']) ? 'selected' : '' ?>><?= Helpers::e($r['name']) ?> (مستوى <?= $r['level'] ?>)</option>
            <?php endforeach; ?>
          </select>
        </td>
        <td><input name="code" form="job-form-<?= $j['id'] ?>" value="<?= Helpers::e($j['code'] ?? '') ?>"></td>
        <td>
          <select name="is_active" form="job-form-<?= $j['id'] ?>">
            <option value="1" <?= $j['is_active'] ? 'selected' : '' ?>>نشط</option>
            <option value="0" <?= !$j['is_active'] ? 'selected' : '' ?>>غير نشط</option>
          </select>
        </td>
        <td>
          <form id="job-form-<?= $j['id'] ?>" method="post" action="/hr/jobs/<?= $j['id'] ?>" style="display:inline">
            <button class="btn btn-sm btn-primary">حفظ</button>
          </form>
        </td>
        <td>
          <form method="post" action="/hr/jobs/<?= $j['id'] ?>/delete" style="display:inline" onsubmit="return confirm('هل تريد حذف الوظيفة؟ سيتم إلغاء ربط الموظفين بها.')">
            <button class="btn btn-sm btn-danger"><i class="fa-solid fa-trash"></i></button>
          </form>
        </td>
      </tr>
      <?php endforeach; ?>
      <?php if (!$jobs): ?><tr><td colspan="8">لا توجد وظائف</td></tr><?php endif; ?>
    </table>
  </div>
</div>
