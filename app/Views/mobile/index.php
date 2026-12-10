<?php use App\Core\Helpers; ?>
<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no">
  <title><?= Helpers::e($title) ?></title>
  <style>
    * { box-sizing: border-box; }
    body { font-family: system-ui, -apple-system, BlinkMacSystemFont, sans-serif; margin: 0; background: #f3f4f6; color: #111; }
    .app { max-width: 480px; margin: 0 auto; min-height: 100vh; background: #fff; }
    header { background: #49233f; color: #fff; padding: 16px; text-align: center; position: sticky; top: 0; z-index: 10; }
    .tabs { display: flex; border-bottom: 1px solid #e5e7eb; background: #fff; }
    .tab { flex: 1; padding: 12px 4px; text-align: center; font-size: 13px; background: none; border: none; color: #6b7280; }
    .tab.active { color: #49233f; border-bottom: 2px solid #49233f; font-weight: 700; }
    .panel { display: none; padding: 16px; }
    .panel.active { display: block; }
    .card { background: #fff; border: 1px solid #e5e7eb; border-radius: 12px; padding: 16px; margin-bottom: 12px; box-shadow: 0 1px 2px rgba(0,0,0,0.05); }
    .btn { display: block; width: 100%; padding: 14px; border: none; border-radius: 10px; background: #49233f; color: #fff; font-size: 16px; margin: 8px 0; }
    .btn.secondary { background: #374151; }
    .btn:disabled { background: #9ca3af; }
    .form-group { margin-bottom: 12px; }
    label { display: block; font-size: 13px; color: #6b7280; margin-bottom: 4px; }
    input, select, textarea { width: 100%; padding: 10px; border: 1px solid #d1d5db; border-radius: 8px; font-size: 15px; }
    .status-badge { display: inline-block; padding: 4px 8px; border-radius: 6px; font-size: 12px; background: #e5e7eb; }
    .loading { text-align: center; padding: 20px; color: #6b7280; }
    .error { color: #dc2626; font-size: 14px; margin-top: 8px; }
    .success { color: #16a34a; font-size: 14px; margin-top: 8px; }
  </style>
</head>
<body>
<div class="app">
  <header>Resto Mobile</header>
  <div class="tabs">
    <button class="tab active" onclick="showTab('attendance')">الحضور</button>
    <button class="tab" onclick="showTab('tasks')">المهام</button>
    <button class="tab" onclick="showTab('approvals')">الموافقات</button>
    <button class="tab" onclick="showTab('requests')">الطلبات</button>
  </div>

  <div id="attendance" class="panel active"></div>
  <div id="tasks" class="panel"></div>
  <div id="approvals" class="panel"></div>
  <div id="requests" class="panel"></div>
</div>

<script>
const TOKEN = <?= json_encode($api_token) ?>;
const API = (path, opts={}) => {
  return fetch(path, Object.assign({headers: {'Authorization': 'Bearer '+TOKEN, 'Content-Type': 'application/json'}}, opts))
    .then(r => r.json()).catch(e => ({ok:false, error:e.message}));
};
function showTab(id) {
  document.querySelectorAll('.tab').forEach(t => t.classList.remove('active'));
  document.querySelectorAll('.panel').forEach(p => p.classList.remove('active'));
  event.target.classList.add('active');
  document.getElementById(id).classList.add('active');
  if (id === 'attendance') loadAttendance();
  if (id === 'tasks') loadTasks();
  if (id === 'approvals') loadApprovals();
  if (id === 'requests') loadRequests();
}
function render(id, html) { document.getElementById(id).innerHTML = html; }
function setLoading(id) { render(id, '<div class="loading">جاري التحميل...</div>'); }
loadAttendance();

async function loadAttendance() {
  setLoading('attendance');
  const res = await API('/api/attendance/status');
  if (!res.ok) { render('attendance', '<div class="error">' + (res.error || 'خطأ') + '</div>'); return; }
  const d = res.data;
  let html = '<div class="card">';
  html += '<h3>حالة الحضور اليوم</h3>';
  html += '<p><strong>دخول:</strong> ' + (d.clock_in || '—') + '</p>';
  html += '<p><strong>خروج:</strong> ' + (d.clock_out || '—') + '</p>';
  if (d.branch) {
    html += '<p><strong>الفرع:</strong> ' + d.branch.name + '</p>';
    html += '<p><small>الإحداثيات: ' + d.branch.latitude + ', ' + d.branch.longitude + ' (نطاق ' + d.branch.allowed_radius_meters + 'م)</small></p>';
  } else if (d.fallback_geofence) {
    html += '<p><small>النطاق العام: ' + d.fallback_geofence.lat + ', ' + d.fallback_geofence.lng + ' (نطاق ' + d.fallback_geofence.radius_m + 'م)</small></p>';
  }
  if (!d.geofence_configured && d.strict) {
    html += '<div class="error" style="margin-top:10px">لم يُضبط النطاق الجغرافي للفرع/النظام. راجع إدارة الموارد البشرية.</div>';
  }
  html += '</div>';
  const disabled = !d.geofence_configured && d.strict ? 'disabled' : '';
  html += '<button class="btn" ' + disabled + ' onclick="clock(\'in\')">تسجيل حضور</button>';
  html += '<button class="btn secondary" ' + disabled + ' onclick="clock(\'out\')">تسجيل انصراف</button>';
  html += '<div id="att-msg"></div>';
  render('attendance', html);
}
function clock(type) {
  const btn = event.target;
  if (btn.disabled) return;
  btn.disabled = true;
  document.getElementById('att-msg').innerHTML = '<div class="loading">جاري تحديد الموقع...</div>';
  if (!navigator.geolocation) {
    document.getElementById('att-msg').innerHTML = '<div class="error">GPS غير مدعوم</div>';
    btn.disabled = false; return;
  }
  navigator.geolocation.getCurrentPosition(async pos => {
    const acc = pos.coords.accuracy || 0;
    if (acc > 250) {
      document.getElementById('att-msg').innerHTML = '<div class="error">دقة الموقع ضعيفة (' + Math.round(acc) + ' م). أعد المحاولة في مكان مفتوح.</div>';
      btn.disabled = false; return;
    }
    const res = await API('/api/attendance/check', {
      method: 'POST',
      body: JSON.stringify({check_type: type, latitude: pos.coords.latitude, longitude: pos.coords.longitude, accuracy: acc})
    });
    if (res.ok) {
      document.getElementById('att-msg').innerHTML = '<div class="success">' + res.message + '</div>';
      loadAttendance();
    } else {
      document.getElementById('att-msg').innerHTML = '<div class="error">' + (res.error || 'خطأ') + '</div>';
    }
    btn.disabled = false;
  }, err => {
    document.getElementById('att-msg').innerHTML = '<div class="error">تعذر الحصول على الموقع: ' + err.message + '</div>';
    btn.disabled = false;
  }, {enableHighAccuracy: true, timeout: 15000, maximumAge: 0});
}

async function loadTasks() {
  setLoading('tasks');
  const res = await API('/api/tasks');
  if (!res.ok) { render('tasks', '<div class="error">' + (res.error || 'خطأ') + '</div>'); return; }
  let html = '<button class="btn" onclick="showTaskForm()">+ مهمة جديدة</button>';
  html += '<div id="task-form"></div>';
  if (!res.data.length) { html += '<div class="loading">لا توجد مهام</div>'; }
  res.data.forEach(t => {
    html += '<div class="card">';
    html += '<h4>' + t.title + ' <span class="status-badge">' + t.status + '</span></h4>';
    html += '<p>' + (t.description || '') + '</p>';
    html += '<p><small>لـ: ' + (t.assignee || '') + ' | الأولوية: ' + (t.priority || 'normal') + ' | تاريخ: ' + (t.due_date || '—') + '</small></p>';
    html += '<select onchange="updateTask(' + t.id + ', this.value)"><option ' + (t.status==='open'?'selected':'') + '>open</option><option ' + (t.status==='in_progress'?'selected':'') + '>in_progress</option><option ' + (t.status==='done'?'selected':'') + '>done</option><option ' + (t.status==='cancelled'?'selected':'') + '>cancelled</option></select>';
    html += '</div>';
  });
  render('tasks', html);
}
async function updateTask(id, status) {
  const res = await API('/api/tasks/' + id + '/status', {method: 'POST', body: JSON.stringify({status})});
  if (res.ok) loadTasks();
  else alert(res.error || 'خطأ');
}
async function showTaskForm() {
  const emp = await API('/api/employees');
  let html = '<div class="card">';
  html += '<div class="form-group"><label>العنوان</label><input id="t-title"></div>';
  html += '<div class="form-group"><label>الوصف</label><textarea id="t-desc"></textarea></div>';
  html += '<div class="form-group"><label>موظف</label><select id="t-assign">' + (emp.data || []).map(e => '<option value="' + e.id + '">' + e.full_name + '</option>').join('') + '</select></div>';
  html += '<div class="form-group"><label>الأولوية</label><select id="t-priority"><option value="low">منخفض</option><option value="normal" selected>عادي</option><option value="high">مرتفع</option><option value="urgent">عاجل</option></select></div>';
  html += '<div class="form-group"><label>تاريخ الاستحقاق</label><input type="date" id="t-due"></div>';
  html += '<button class="btn" onclick="saveTask()">حفظ</button><div id="task-msg"></div>';
  html += '</div>';
  document.getElementById('task-form').innerHTML = html;
}
async function saveTask() {
  const res = await API('/api/tasks', {method: 'POST', body: JSON.stringify({
    title: document.getElementById('t-title').value,
    description: document.getElementById('t-desc').value,
    assigned_to: document.getElementById('t-assign').value,
    priority: document.getElementById('t-priority').value,
    due_date: document.getElementById('t-due').value
  })});
  if (res.ok) { document.getElementById('task-form').innerHTML = ''; loadTasks(); }
  else document.getElementById('task-msg').innerHTML = '<div class="error">' + (res.error || 'خطأ') + '</div>';
}


async function loadApprovals() {
  setLoading('approvals');
  const [legacy, wf] = await Promise.all([API('/api/approvals'), API('/api/workflows/pending')]);
  let html = '';
  const legacyRows = legacy.data || [];
  const wfRows = wf.data || [];
  if (!legacyRows.length && !wfRows.length) { render('approvals', '<div class="loading">لا توجد طلبات معلقة</div>'); return; }
  legacyRows.forEach(r => {
    html += '<div class="card"><h4>' + (r.workflow_name || r.entity_type) + '</h4>';
    html += '<p><small>من: ' + (r.requester_name || '') + '</small></p>';
    html += '<textarea id="notes-' + r.id + '" placeholder="ملاحظات"></textarea>';
    html += '<button class="btn" onclick="decideApproval(' + r.id + ', \'approved\', \'legacy\')">موافقة</button>';
    html += '<button class="btn secondary" onclick="decideApproval(' + r.id + ', \'rejected\', \'legacy\')">رفض</button></div>';
  });
  wfRows.forEach(r => {
    html += '<div class="card"><h4>' + r.template_name + '</h4>';
    html += '<p>' + r.title + '</p>';
    html += '<textarea id="notes-wf-' + r.id + '" placeholder="ملاحظات"></textarea>';
    html += '<button class="btn" onclick="decideApproval(' + r.id + ', \'approved\', \'workflow\')">موافقة</button>';
    html += '<button class="btn secondary" onclick="decideApproval(' + r.id + ', \'rejected\', \'workflow\')">رفض</button></div>';
  });
  render('approvals', html);
}
async function decideApproval(id, decision, kind) {
  const notes = document.getElementById('notes-' + (kind === 'workflow' ? 'wf-' : '') + id).value;
  const path = kind === 'workflow' ? '/api/workflows/requests/' + id + '/decide' : '/api/approvals/' + id + '/decide';
  const res = await API(path, {method: 'POST', body: JSON.stringify({decision, notes})});
  if (res.ok) loadApprovals();
  else alert(res.error || 'خطأ');
}

async function loadRequests() {
  setLoading('requests');
  const items = await API('/api/mobile/items');
  const opts = (items.data || []).map(i => '<option value="' + i.id + '">' + i.name + '</option>').join('');
  let html = '<div class="card"><h3>طلب مواد</h3>';
  html += '<div class="form-group"><label>المادة</label><select id="mr-item">' + opts + '</select></div>';
  html += '<div class="form-group"><label>الكمية</label><input type="number" id="mr-qty"></div>';
  html += '<div class="form-group"><label>السبب</label><input id="mr-reason"></div>';
  html += '<button class="btn" onclick="saveMaterialRequest()">إرسال طلب مواد</button>';
  html += '<div id="mr-msg"></div></div>';
  html += '<div class="card"><h3>طلب شراء</h3>';
  html += '<div class="form-group"><label>المادة/الاسم</label><select id="pr-item">' + opts + '</select></div>';
  html += '<div class="form-group"><label>الكمية</label><input type="number" id="pr-qty"></div>';
  html += '<div class="form-group"><label>ملاحظات</label><input id="pr-notes"></div>';
  html += '<button class="btn" onclick="savePurchaseRequest()">إرسال طلب شراء</button>';
  html += '<div id="pr-msg"></div></div>';

  html += '<div class="card"><h3>طلب نسيان بصمة</h3>';
  html += '<div class="form-group"><label>نسيان</label>';
  html += '<select id="ma-type"><option value="in">بصمة دخول</option><option value="out">بصمة خروج</option></select></div>';
  html += '<div class="form-group"><label>التاريخ والوقت</label><input type="datetime-local" id="ma-datetime"></div>';
  html += '<div class="form-group"><label>السبب / الملاحظات</label><textarea id="ma-reason"></textarea></div>';
  html += '<button class="btn" onclick="saveMissingAttendanceRequest()">إرسال طلب نسيان بصمة</button>';
  html += '<div id="ma-msg"></div></div>';

  html += '<div class="card"><h3>طلباتي</h3><div id="my-req"></div></div>';
  render('requests', html);
  loadMyRequests();
}
async function saveMaterialRequest() {
  const res = await API('/api/material-requests', {method: 'POST', body: JSON.stringify({
    items: [{item_id: document.getElementById('mr-item').value, requested_qty: document.getElementById('mr-qty').value, purpose: document.getElementById('mr-reason').value}],
    reason: document.getElementById('mr-reason').value
  })});
  if (res.ok) {
    await API('/api/material-requests/' + res.id + '/submit', {method: 'POST'});
    document.getElementById('mr-msg').innerHTML = '<div class="success">تم إرسال طلب المواد للموافقة</div>';
    loadMyRequests();
  } else {
    document.getElementById('mr-msg').innerHTML = '<div class="error">' + (res.error || 'خطأ') + '</div>';
  }
}
async function savePurchaseRequest() {
  const res = await API('/api/purchasing/requests', {method: 'POST', body: JSON.stringify({
    item_id: document.getElementById('pr-item').value,
    qty: document.getElementById('pr-qty').value,
    item_notes: document.getElementById('pr-notes').value,
    notes: document.getElementById('pr-notes').value
  })});
  if (res.ok) {
    document.getElementById('pr-msg').innerHTML = '<div class="success">تم إرسال طلب الشراء للموافقة</div>';
    loadMyRequests();
  } else {
    document.getElementById('pr-msg').innerHTML = '<div class="error">' + (res.error || 'خطأ') + '</div>';
  }
}
async function loadMyRequests() {
  const [mr, pr, ma] = await Promise.all([API('/api/material-requests'), API('/api/purchasing/requests'), API('/api/missing-attendance')]);
  let html = '';
  (mr.data || []).forEach(r => {
    html += '<p><strong>[MR] ' + r.request_no + '</strong> — ' + r.status + ' — ' + (r.reason || '') + '</p>';
  });
  (pr.data || []).forEach(r => {
    html += '<p><strong>[PR] ' + r.request_no + '</strong> — ' + r.status + '</p>';
  });
  const typeLabels = {in: 'دخول', out: 'خروج'};
  (ma.data || []).forEach(r => {
    const dt = r.clock_in_at || r.clock_out_at;
    html += '<p><strong>[نسيان بصمة] ' + (typeLabels[r.request_type] || r.request_type) + '</strong> — ' + r.status;
    if (dt) html += ' | ' + new Date(dt).toLocaleString('ar-AE', {hour12: false});
    html += '</p>';
  });
  document.getElementById('my-req').innerHTML = html || '<p>لا توجد طلبات</p>';
}

function formatMissingAttDateTime(value) {
  if (!value) return null;
  // datetime-local يُعيد YYYY-MM-DDTHH:MM؛ نحوّله إلى YYYY-MM-DD HH:MM:00
  return value.replace('T', ' ') + ':00';
}

async function saveMissingAttendanceRequest() {
  const type = document.getElementById('ma-type').value;
  const payload = { request_type: type, reason: document.getElementById('ma-reason').value };
  const dateTime = formatMissingAttDateTime(document.getElementById('ma-datetime').value);
  if (type === 'in') {
    payload.clock_in_at = dateTime;
  } else if (type === 'out') {
    payload.clock_out_at = dateTime;
  }
  const btn = event.target;
  btn.disabled = true;
  const res = await API('/api/missing-attendance', {method: 'POST', body: JSON.stringify(payload)});
  btn.disabled = false;
  if (res.ok) {
    document.getElementById('ma-msg').innerHTML = '<div class="success">تم إرسال طلب نسيان البصمة</div>';
    document.getElementById('ma-reason').value = '';
    document.getElementById('ma-datetime').value = '';
    loadMyRequests();
  } else {
    document.getElementById('ma-msg').innerHTML = '<div class="error">' + (res.error || 'خطأ') + '</div>';
  }
}


</script>
</body>
</html>
