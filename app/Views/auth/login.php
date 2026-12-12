<?php
$restoBrand = \App\Core\Tenant::brand();
$escape = static fn(string $text): string => htmlspecialchars($text, ENT_QUOTES, 'UTF-8');
?>
<!DOCTYPE html>
<html dir="rtl" lang="ar">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>تسجيل الدخول - Resto</title>
<link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.2/css/all.min.css">
<link rel="stylesheet" href="/assets/css/app.css?v=almarai1">
<meta name="theme-color" content="#49233f">
<link rel="icon" type="image/png" href="/assets/icons/resto-192.png">
<script>
(function() {
  if (localStorage.getItem('theme') === 'dark') {
    document.documentElement.classList.add('dark');
  }
})();
</script>
</head>
<body<?= $restoBrand['name'] ? ' style="--brand-dark:' . htmlspecialchars($restoBrand['primary']) . ';--brand:' . htmlspecialchars($restoBrand['primary']) . ';--brand-accent:' . htmlspecialchars($restoBrand['accent']) . '"' : '' ?>>
<main class="login-page">
  <div class="resto-sign-in">
    <section class="resto-sign-in-brand" aria-label="Resto">
      <img src="<?= $escape($restoBrand['logo'] ?? '/assets/images/resto-mark.png') ?>" alt="" class="resto-sign-in-mark">
      <p class="resto-sign-in-wordmark" dir="ltr">Resto</p>
      <p class="resto-sign-in-tagline">شغل مطعمك بمكان واحد</p>
      <?php if ($restoBrand['name']): ?><p class="resto-sign-in-organization"><?= $escape($restoBrand['name']) ?></p><?php endif; ?>
    </section>

    <section class="login-box resto-sign-in-form" aria-labelledby="login-title">
      <h1 id="login-title">تسجيل الدخول</h1>
      <?php if (!empty($error)): ?>
        <div class="alert alert-danger" role="alert"><?= $escape($error) ?></div>
      <?php endif; ?>
      <form method="post" action="/login">
        <input type="hidden" name="login_csrf" value="<?= $escape($_SESSION['login_csrf'] ?? '') ?>">
        <div class="form-row">
          <label for="resto-username">اسم المستخدم</label>
          <input id="resto-username" type="text" name="username" autocomplete="username" autocapitalize="none" spellcheck="false" dir="auto" required
            <?= \App\Core\Tenant::enabled() ? 'placeholder="مثال: cashier@restaurant"' : '' ?>>
        </div>
        <div class="form-row">
          <label for="resto-password">كلمة المرور</label>
          <input id="resto-password" type="password" name="password" autocomplete="current-password" required>
        </div>
        <button type="submit" class="btn resto-sign-in-submit">دخول</button>
      </form>
    </section>
  </div>
</main>
</body>
</html>
