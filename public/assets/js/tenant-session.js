const restoStoreScope = document.querySelector('meta[name="resto-store-scope"]').content;
const restoFetch = window.fetch.bind(window);
window.fetch = function (input, init) {
  const url = new URL(input instanceof Request ? input.url : input, location.href);
  if (url.origin !== location.origin) return restoFetch(input, init);
  const headers = new Headers(init?.headers ?? (input instanceof Request ? input.headers : undefined));
  headers.set('X-Resto-Session-Scope', restoStoreScope);
  return restoFetch(input, { ...init, headers });
};

const restoXhrUrl = new WeakMap();
const restoXhrOpen = XMLHttpRequest.prototype.open;
const restoXhrSend = XMLHttpRequest.prototype.send;
XMLHttpRequest.prototype.open = function (method, url, ...args) {
  restoXhrUrl.set(this, new URL(url, location.href));
  return restoXhrOpen.call(this, method, url, ...args);
};
XMLHttpRequest.prototype.send = function (...args) {
  if (restoXhrUrl.get(this)?.origin === location.origin) {
    this.setRequestHeader('X-Resto-Session-Scope', restoStoreScope);
  }
  return restoXhrSend.apply(this, args);
};

document.addEventListener('formdata', (event) => {
  const form = event.target;
  if (form.method.toLowerCase() === 'post' && new URL(form.action, location.href).origin === location.origin) {
    event.formData.set('_resto_scope', restoStoreScope);
  }
}, true);

document.addEventListener('submit', (event) => {
  const form = event.target;
  if (form.method.toLowerCase() !== 'post' || new URL(form.action, location.href).origin !== location.origin) return;
  let field = form.elements.namedItem('_resto_scope');
  if (!field) {
    field = Object.assign(document.createElement('input'), { type: 'hidden', name: '_resto_scope' });
    form.append(field);
  }
  field.value = restoStoreScope;
}, true);

window.addEventListener('pageshow', (event) => {
  if (event.persisted) location.reload();
});
