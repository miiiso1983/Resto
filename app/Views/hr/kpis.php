<?php use App\Core\Helpers; ?>
<script>
var KPI_JOBS = <?= json_encode(array_map(fn($j) => [
    'id' => (int)$j['id'],
    'title' => (string)$j['title'],
    'department_id' => $j['department_id'] ? (int)$j['department_id'] : null,
], $jobs), JSON_UNESCAPED_UNICODE) ?>;
</script>
<div class="card">
  <h3>إضافة مؤشر أداء</h3>
  <form method="post" action="/hr/kpis">
    <div class="form-row"><label>الاسم</label><input name="name" required maxlength="150"></div>
    <div class="form-row"><label>الوصف</label><textarea name="description" rows="2"></textarea></div>
    <div class="form-row"><label>الوزن (%)</label><input type="number" name="weight" min="0" max="100" step="0.01" value="0"></div>
    <div class="form-row"><label>القسم</label>
      <div>
        <select id="add_kpi_departments" class="kpi-dept-select" data-target="#add_kpi_jobs" multiple data-placeholder="كل الأقسام (للتصفية فقط)">
          <?php foreach ($departments as $d): ?>
          <option value="<?= $d['id'] ?>"><?= Helpers::e($d['name']) ?></option>
          <?php endforeach; ?>
        </select>
        <button type="button" class="btn btn-sm btn-light kpi-select-all" data-target="#add_kpi_departments">اختيار الكل</button>
      </div>
    </div>
    <div class="form-row"><label>الوظيفة المرتبطة</label>
      <div>
        <select name="job_id[]" id="add_kpi_jobs" class="kpi-job-select" multiple data-placeholder="عام (لكل الوظائف)">
          <?php foreach ($jobs as $j): ?>
          <option value="<?= $j['id'] ?>" data-department-id="<?= (int)($j['department_id'] ?? 0) ?>"><?= Helpers::e($j['title']) ?></option>
          <?php endforeach; ?>
        </select>
        <button type="button" class="btn btn-sm btn-light kpi-select-all" data-target="#add_kpi_jobs">اختيار الكل</button>
      </div>
    </div>
    <button class="btn btn-success">إضافة</button>
  </form>
</div>

<div class="card">
  <h4>قائمة مؤشرات الأداء</h4>
  <div style="overflow:auto">
    <table>
      <tr><th>الاسم</th><th>الوصف</th><th>الوزن (%)</th><th>القسم</th><th>الوظيفة المرتبطة</th><th>الحالة</th><th>حفظ</th><th></th></tr>
      <?php foreach ($kpis as $k):
        $rowJobIds = array_filter(array_map('intval', explode(',', (string)($k['job_ids'] ?? ''))));
      ?>
      <tr>
        <td><input name="name" form="kpi-form-<?= $k['id'] ?>" value="<?= Helpers::e($k['name']) ?>" required maxlength="150"></td>
        <td><input name="description" form="kpi-form-<?= $k['id'] ?>" value="<?= Helpers::e($k['description'] ?? '') ?>"></td>
        <td><input type="number" name="weight" form="kpi-form-<?= $k['id'] ?>" min="0" max="100" step="0.01" value="<?= $k['weight'] ?>" style="width:80px"></td>
        <td>
          <select id="dept_edit_<?= $k['id'] ?>" class="kpi-dept-select" data-target="#jobs_edit_<?= $k['id'] ?>" multiple data-placeholder="كل الأقسام (للتصفية فقط)">
            <?php foreach ($departments as $d): ?>
            <option value="<?= $d['id'] ?>"><?= Helpers::e($d['name']) ?></option>
            <?php endforeach; ?>
          </select>
          <button type="button" class="btn btn-sm btn-light kpi-select-all" data-target="#dept_edit_<?= $k['id'] ?>">اختيار الكل</button>
        </td>
        <td>
          <select name="job_id[]" id="jobs_edit_<?= $k['id'] ?>" class="kpi-job-select" form="kpi-form-<?= $k['id'] ?>" multiple data-placeholder="عام (لكل الوظائف)">
            <?php foreach ($jobs as $j): ?>
            <option value="<?= $j['id'] ?>" data-department-id="<?= (int)($j['department_id'] ?? 0) ?>" <?= in_array((int)$j['id'], $rowJobIds, true) ? 'selected' : '' ?>><?= Helpers::e($j['title']) ?></option>
            <?php endforeach; ?>
          </select>
          <button type="button" class="btn btn-sm btn-light kpi-select-all" data-target="#jobs_edit_<?= $k['id'] ?>">اختيار الكل</button>
        </td>
        <td><span class="badge badge-<?= $k['is_active'] ? 'success' : 'secondary' ?>"><?= $k['is_active'] ? 'فعال' : 'معطل' ?></span></td>
        <td>
          <form id="kpi-form-<?= $k['id'] ?>" method="post" action="/hr/kpis/<?= $k['id'] ?>" style="display:inline">
            <button class="btn btn-sm btn-primary">حفظ</button>
          </form>
        </td>
        <td>
          <form method="post" action="/hr/kpis/<?= $k['id'] ?>/toggle" style="display:inline">
            <button class="btn btn-sm btn-<?= $k['is_active'] ? 'warning' : 'success' ?>"><?= $k['is_active'] ? 'إيقاف' : 'تفعيل' ?></button>
          </form>
        </td>
      </tr>
      <?php endforeach; ?>
      <?php if (!$kpis): ?><tr><td colspan="8">لا توجد مؤشرات</td></tr><?php endif; ?>
    </table>
  </div>
</div>

<script>
(function(){
  function jobsForDepartments(deptIds) {
    if (!deptIds.length) return KPI_JOBS;
    return KPI_JOBS.filter(function(j) {
      return j.department_id && deptIds.indexOf(String(j.department_id)) !== -1;
    });
  }

  function rebuildJobSelect(jobSelect, deptIds) {
    var allowed = jobsForDepartments(deptIds);
    var prevSelected = Array.prototype.map.call(jobSelect.selectedOptions, function(o) { return o.value; });
    var wasS2 = jobSelect.classList.contains('select2-hidden-accessible');
    if (wasS2 && window.jQuery) jQuery(jobSelect).select2('destroy');
    jobSelect.innerHTML = '';
    allowed.forEach(function(j) {
      var opt = document.createElement('option');
      opt.value = j.id;
      opt.textContent = j.title;
      opt.setAttribute('data-department-id', j.department_id || '');
      if (prevSelected.indexOf(String(j.id)) !== -1) opt.selected = true;
      jobSelect.appendChild(opt);
    });
    if (window.reinitSelect2) window.reinitSelect2(jobSelect);
  }

  document.querySelectorAll('.kpi-dept-select').forEach(function(deptSelect) {
    var jobSelect = document.querySelector(deptSelect.getAttribute('data-target'));
    if (!jobSelect || !window.jQuery) return;
    jQuery(deptSelect).on('change', function() {
      var deptIds = Array.prototype.map.call(deptSelect.selectedOptions, function(o) { return o.value; });
      rebuildJobSelect(jobSelect, deptIds);
    });
  });

  document.querySelectorAll('.kpi-select-all').forEach(function(btn) {
    btn.addEventListener('click', function() {
      var target = document.querySelector(btn.getAttribute('data-target'));
      if (!target) return;
      Array.prototype.forEach.call(target.options, function(o) { if (!o.disabled) o.selected = true; });
      if (window.jQuery) jQuery(target).trigger('change');
    });
  });
})();
</script>
