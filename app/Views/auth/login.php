<?php $restoBrand = \App\Core\Tenant::brand(); ?>
<!DOCTYPE html>
<html dir="rtl" lang="ar">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>تسجيل الدخول - Resto</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Cairo:wght@400;500;600;700;800&display=swap">
<link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.2/css/all.min.css">
<link rel="stylesheet" href="/assets/css/app.css?v=resto1">
<meta name="theme-color" content="#49233f">
<script>
(function() {
  if (localStorage.getItem('theme') === 'dark') {
    document.documentElement.classList.add('dark');
  }
})();
</script>
</head>
<body<?= $restoBrand['name'] ? ' style="--brand-dark:' . htmlspecialchars($restoBrand['primary']) . ';--brand:' . htmlspecialchars($restoBrand['primary']) . ';--brand-accent:' . htmlspecialchars($restoBrand['accent']) . '"' : '' ?>>
<div class="login-page">
  <div class="login-box">
    <img src="<?= htmlspecialchars($restoBrand['logo'] ?? '/assets/images/logo.webp') ?>" alt="Resto" class="login-logo">
<h1>Resto</h1>
    <?php if ($restoBrand['name']): ?><p><?= htmlspecialchars($restoBrand['name']) ?></p><?php endif; ?>
    <?php if (!empty($error)): ?>
      <div class="alert alert-danger"><?= htmlspecialchars($error) ?></div>
    <?php endif; ?>
    <form method="post" action="/login">
      <?php if (\App\Core\Tenant::enabled()): ?>
      <div class="form-row"><label for="org">رمز المؤسسة</label>
        <input name="org" id="org" dir="ltr" required value="<?= htmlspecialchars($restoBrand['slug'] ?? '') ?>">
      </div>
      <?php endif; ?>
      <div class="form-row">
        <label>اسم المستخدم</label>
        <input type="text" name="username" required autofocus>
      </div>
      <div class="form-row">
        <label>كلمة المرور</label>
        <input type="password" name="password" required>
      </div>
      <button type="submit" class="btn" style="width:100%">دخول</button>
    </form>
  </div>
</div>
</body>
</html>
