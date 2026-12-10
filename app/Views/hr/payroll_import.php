<?php use App\Core\Helpers; ?>
<div class="card">
  <h3>استيراد بيانات الرواتب التاريخية</h3>
  <p>استورد بيانات التأمينات، التيبس، الضمان الاجتماعي، التحميلات، تذاكر السفر، والسلف جميعها في ملف Excel/CSV واحد. كل صف يحدد نوعه بعمود <strong>type</strong>.</p>
</div>

<div class="card" style="margin-top:15px">
  <h4>القالب والاستيراد الموحد</h4>
  <p>حمل القالب الموحد أدناه؛ يحتوي على جميع الأعمدة مع أمثلة جاهزة لكل نوع.</p>
  <a href="/hr/payroll/import-template" class="btn btn-outline" style="margin-bottom:15px">تحميل قالب Excel موحد</a>

  <hr style="margin:15px 0">

  <form method="post" action="/hr/payroll/import-all" enctype="multipart/form-data" class="form-inline">
    <div class="form-row"><label>ملف Excel أو CSV</label><input type="file" name="import_file" accept=".xlsx,.xls,.csv" required></div>
    <button class="btn btn-primary">استيراد الملف الموحد</button>
  </form>
</div>

<div class="card" style="margin-top:15px">
  <h4>استيراد رواتب تاريخية كاملة (فترات سابقة)</h4>
  <p>لاستيراد كشف راتب كامل لفترة سابقة (مثل يوليو أو أغسطس) دفعة واحدة: كود/اسم الموظف، الراتب الأساسي، البدلات، الاستقطاعات، والصافي. تُنشأ الرواتب بحالة <strong>مسودة</strong>، وعند اعتمادها لاحقاً من كشف الرواتب تُنشأ قيود المحاسبة تلقائياً بنفس قواعد ترحيل العجز إلى سلفة عند سلبية الصافي.</p>
  <a href="/hr/payroll/import-historical-template" class="btn btn-outline" style="margin-bottom:15px">تحميل قالب الرواتب التاريخية</a>

  <hr style="margin:15px 0">

  <form method="post" action="/hr/payroll/import-historical" enctype="multipart/form-data" class="form-inline">
    <div class="form-row"><label>ملف Excel أو CSV</label><input type="file" name="import_file" accept=".xlsx,.xls,.csv" required></div>
    <button class="btn btn-primary">استيراد الرواتب التاريخية</button>
  </form>

  <ul style="margin-top:15px">
    <li><strong>emp_code:</strong> رمز الموظف (مطلوب).</li>
    <li><strong>emp_name:</strong> اسم الموظف (اختياري، للمراجعة فقط، لا يُستخدم في المطابقة).</li>
    <li><strong>period:</strong> الفترة بالشكل YYYY-MM (مطلوبة).</li>
    <li><strong>base_salary:</strong> الراتب الأساسي (مطلوب).</li>
    <li><strong>allowances / deductions:</strong> إجمالي البدلات والاستقطاعات لتلك الفترة (اختياري، افتراضي 0).</li>
    <li><strong>net_salary:</strong> صافي الراتب الفعلي للفترة (مطلوب). إن كان سالباً، يُصفَّر الصافي وتُنشأ سلفة تلقائية بقيمة العجز تُخصم من الشهر التالي، كما هو معمول به في الاحتساب العادي.</li>
    <li>لا يمكن استيراد فترة سبق اعتماد أو صرف راتبها لنفس الموظف — يجب أن تكون مسودة أو غير موجودة.</li>
  </ul>
</div>

<div class="card" style="margin-top:15px">
  <h4>تعليمات الأعمدة</h4>
  <ul>
    <li><strong>emp_code:</strong> رمز الموظف الموجود في النظام (مطلوب لكل الأنواع).</li>
    <li><strong>type:</strong> نوع السجل. القيم المسموحة: <code>insurance</code> / <code>tips</code> / <code>social_security</code> / <code>loadings</code> / <code>travel_tickets</code> / <code>advances</code> (أو بالعربية: تأمين، تيبس، ضمان، تحميلات، تذاكر، سلف).</li>
    <li><strong>period:</strong> الفترة بالشكل YYYY-MM (مطلوبة لكل الأنواع ما عدا السلف).</li>
    <li><strong>amount:</strong> المبلغ بالدينار (مطلوب للتأمين، الضمان، التحميلات، تذاكر السفر، السلف).</li>
    <li><strong>full_amount / working_days:</strong> للتيبس فقط (المبلغ الكامل وعدد أيام الدوام).</li>
    <li><strong>category:</strong> للتحميلات فقط.</li>
    <li><strong>departure_date / return_date / travel_method:</strong> لتذاكر السفر (اختياري).</li>
    <li><strong>installments:</strong> للسلف (عدد الأقساط).</li>
    <li><strong>is_long_term:</strong> للسلف: 1 = طويلة الأجل، 0 أو فارغ = قصيرة.</li>
    <li><strong>approved_at:</strong> للسلف: تاريخ الموافقة (YYYY-MM-DD).</li>
    <li><strong>reason / notes:</strong> نص إضافي (اختياري).</li>
  </ul>

  <h4 style="margin-top:15px">الأعمدة المطلوبة حسب النوع</h4>
  <table class="table table-sm" style="margin-top:10px">
    <thead>
      <tr><th>type</th><th>الأعمدة المطلوبة</th></tr>
    </thead>
    <tbody>
      <tr><td>insurance</td><td>emp_code, period, amount</td></tr>
      <tr><td>tips</td><td>emp_code, period, full_amount, working_days</td></tr>
      <tr><td>social_security</td><td>emp_code, period, amount</td></tr>
      <tr><td>loadings</td><td>emp_code, period, category, amount</td></tr>
      <tr><td>travel_tickets</td><td>emp_code, period, amount</td></tr>
      <tr><td>advances</td><td>emp_code, amount, installments</td></tr>
    </tbody>
  </table>
</div>

<p style="margin-top:10px">
  <a href="/hr/payroll">← العودة إلى كشف الرواتب</a>
</p>
