<?php $escape = static fn($value): string => htmlspecialchars((string)$value, ENT_QUOTES, 'UTF-8'); ?>
<!doctype html>
<html lang="ar" dir="rtl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>دعوة إدارة Resto</title>
<link rel="stylesheet" href="/assets/css/app.css?v=almarai1">
</head>
<body>
<main class="login-page">
<div class="login-box">
  <h1>دعوة إدارة <?= $escape($invite['name']) ?></h1>
  <p>اسم المستخدم <bdi><?= $escape($invite['username'] . '@' . $invite['slug']) ?></bdi></p>
  <?php if ($error): ?><p class="alert alert-danger"><?= $escape($error) ?></p><?php endif; ?>
  <form method="post" action="/join">
    <input type="hidden" name="token" value="<?= $escape($token) ?>">
    <div class="form-row"><label for="manager-name">الاسم الكامل</label><input id="manager-name" name="name" maxlength="120" required></div>
    <div class="form-row"><label for="manager-password">كلمة مرور جديدة</label><input id="manager-password" name="password" type="password" minlength="16" maxlength="72" required autocomplete="new-password"></div>
    <button class="btn btn-primary">قبول الدعوة</button>
  </form>
</div>
</main>
</body>
</html>
