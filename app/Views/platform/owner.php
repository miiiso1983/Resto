<?php
$escape = static fn($value): string => htmlspecialchars((string)$value, ENT_QUOTES, 'UTF-8');
$csrf = '<input type="hidden" name="csrf" value="' . $escape($_SESSION['csrf']) . '">';
$statuses = ['pending' => 'بانتظار التجهيز', 'ready' => 'جاهزة للتفعيل', 'active' => 'نشطة', 'suspended' => 'معلّقة'];
?>
<!doctype html>
<html lang="ar" dir="rtl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>مالك Resto</title>
<link rel="stylesheet" href="/assets/css/app.css?v=almarai1">
</head>
<body>
<main style="max-width:1000px;margin:32px auto;padding:0 20px">
<header class="resto-owner-header">
  <img src="/assets/images/resto-mark.png" alt="" width="56" height="56">
  <h1>لوحة مالك Resto</h1>
</header>
<?php if ($error): ?><p class="alert alert-danger"><?= $escape($error) ?></p><?php endif; ?>
<form method="post" action="/owner/logout"><?= $csrf ?><button class="btn">خروج</button></form>
<?php if ($invite): ?>
  <div class="alert alert-success"><label for="invite-link">رابط الدعوة للمشاركة مع المدير خلال 48 ساعة</label>
  <input id="invite-link" type="text" readonly value="<?= $escape($invite) ?>">
  <script>const link = document.getElementById('invite-link'); link.value = new URL(link.value, location.origin).href;</script></div>
<?php endif; ?>
<section class="card">
<h2>إضافة مؤسسة</h2>
<form method="post" action="/owner/create">
  <?= $csrf ?>
  <div class="form-row"><label for="org-name">اسم المؤسسة</label><input id="org-name" name="name" maxlength="120" required></div>
  <div class="form-row"><label for="slug">رمز المؤسسة لتسجيل الدخول</label><input id="slug" name="slug" dir="ltr" pattern="[a-z][a-z0-9\-]{1,29}" required></div>
  <div class="form-row"><label for="kind">النوع</label><select id="kind" name="kind"><option value="restaurant">مطعم</option><option value="chain">سلسلة</option></select></div>
  <button class="btn btn-primary">إضافة</button>
</form>
</section>
<?php foreach ($organizations as $org):
    $fields = $csrf . '<input type="hidden" name="id" value="' . (int)$org['id'] . '">';
?>
<section class="card">
  <h2><?= $escape($org['name']) ?></h2>
  <p><bdi><?= $escape($org['slug']) ?></bdi> · <?= $org['kind'] === 'chain' ? 'سلسلة' : 'مطعم' ?> · <?= $statuses[$org['status']] ?></p>
  <?php if ($org['status'] !== 'pending'): ?>
  <form method="post" action="/owner/status">
    <?= $fields ?>
    <button class="btn btn-primary" name="status" value="<?= $org['status'] === 'active' ? 'suspended' : 'active' ?>">
      <?= $org['status'] === 'active' ? 'تعليق' : 'تفعيل' ?>
    </button>
  </form>
  <?php endif; ?>
  <?php if ($org['status'] === 'active'): ?>
    <p><a href="/login?org=<?= $escape($org['slug']) ?>">صفحة دخول المؤسسة</a></p>
    <form method="post" action="/owner/invite">
      <?= $fields ?>
      <label>اسم مستخدم المدير <input name="username" maxlength="50" required></label>
      <button class="btn btn-primary">إنشاء رابط دعوة</button>
    </form>
  <?php endif; ?>
  <details><summary>هوية المؤسسة</summary>
    <form method="post" action="/owner/brand" enctype="multipart/form-data">
      <?= $fields ?>
      <div class="form-row"><label>الاسم <input name="name" value="<?= $escape($org['name']) ?>" maxlength="120" required></label></div>
      <div class="form-row"><label>اللون الرئيسي <input type="color" name="primary" value="<?= $escape($org['primary_color']) ?>"></label></div>
      <div class="form-row"><label>اللون الثانوي <input type="color" name="accent" value="<?= $escape($org['accent_color']) ?>"></label></div>
      <div class="form-row"><label>الشعار <input type="file" name="logo" accept="image/png,image/jpeg,image/webp"></label></div>
      <button class="btn btn-primary">حفظ الهوية</button>
    </form>
  </details>
</section>
<?php endforeach; ?>
</main>
</body>
</html>
