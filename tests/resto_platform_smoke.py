"""End-to-end smoke test against a disposable Resto instance on loopback."""
import argparse
import base64
from http.cookiejar import CookieJar
import json
from pathlib import Path
import re
import secrets
import subprocess
from urllib.error import HTTPError
from urllib.parse import urlencode
from urllib.request import HTTPCookieProcessor, HTTPRedirectHandler, Request, build_opener


PNG = base64.b64decode(
    "iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAACXBIWXMAAA7EAAAOxAGVKw4bAAAAFklEQVQImWOcFprCwMDAxMDAwMDAAAAQEAFTm1bk9wAAAABJRU5ErkJggg=="
)


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


class Client:
    def __init__(self, port):
        self.opener = build_opener(NoRedirect(), HTTPCookieProcessor(CookieJar()))
        self.base = f"http://127.0.0.1:{port}"

    def request(self, path, *, form=None, data=None, body=None, token=None, headers=None, status=200, method=None, location=None):
        headers = dict(headers or {})
        if form is not None:
            body = urlencode(form).encode()
        if data is not None:
            body = json.dumps(data).encode()
            headers["Content-Type"] = "application/json"
        if token:
            headers["Authorization"] = f"Bearer {token}"
        request = Request(self.base + path, body, headers, method=method)
        try:
            response = self.opener.open(request, timeout=15)
        except HTTPError as error:
            response = error
        with response:
            raw = response.read()
            assert response.code == status, f"{path}: expected {status}, got {response.code}"
            if location is not None:
                assert response.headers.get("Location") == location, f"{path}: unexpected login destination"
            if "application/json" in response.headers.get("Content-Type", ""):
                return json.loads(raw)
            return raw


def owner_csrf(owner):
    return re.search(rb'name="csrf" value="([a-f0-9]+)"', owner.request("/owner"))[1].decode()


def activate_and_invite(owner, slug, csrf, port):
    panel = owner.request("/owner")
    section = next(part for part in panel.split(b"<section") if f"<bdi>{slug}</bdi>".encode() in part)
    org_id = int(re.search(rb'name="id" value="([0-9]+)"', section)[1])
    owner.request("/owner/status", form=dict(csrf=csrf, id=org_id, status="active"), status=302)
    owner.request("/owner/invite", form=dict(csrf=csrf, id=org_id, username="manager"), status=302)
    token = re.search(rb'/join\?token=([a-f0-9]+)', owner.request("/owner"))[1].decode()
    web, mobile = Client(port), Client(port)
    web.request(f"/join?token={token}")
    password = secrets.token_hex(20)
    web.request("/join", form=dict(token=token, name=f"Manager {slug}", password=password), status=302)
    web.request(f"/join?token={token}", status=404)
    return org_id, web, mobile, password


def login(web, mobile, slug, password, status=200):
    web.request("/login", form=dict(username=f"manager@{slug}", password=password), status=302)
    assert slug.encode() in web.request("/dashboard")
    return mobile.request("/api/login", data=dict(username=f"manager@{slug}", password=password), status=status)["token"]


def add_menu(mobile, token, label, price):
    return mobile.request("/api/menu/items", token=token, data=dict(
        category_id=1, name=label, price=price,
        image_base64="data:image/png;base64," + base64.b64encode(PNG).decode(),
    ))["id"]


def add_order(web, item, price):
    return web.request("/pos/checkout", data=dict(
        order_type="takeaway", cart=[dict(id=item, qty=1, price=price)]
    ))["order_id"]


def staff_session(manager, port, slug, username, role):
    password = secrets.token_hex(20)
    manager.request("/admin/users", form=dict(username=username, full_name=f"Synthetic {username}",
        password=password, role_id=role, branch_id=1), status=302)
    staff = Client(port)
    staff.request("/login", form=dict(username=f"{username}@{slug}", password=password), status=302,
                  location="/pos" if role == 8 else "/kitchen")
    return staff


def finish_order(kitchen, cashier, order, price, label):
    assert any(row["order_id"] == order and row["items"][0]["name"] == label
               for row in kitchen.request("/kitchen/data")["orders"])
    assert kitchen.request(f"/kitchen/order/{order}/ready", form={})["success"]
    cashier.request(f"/orders/{order}/pay", form=dict(amount=price, method="cash"), status=302)
    cashier.request(f"/orders/{order}/status", form=dict(status="completed"), status=302)


def run(port, owner_user, password_file):
    owner = Client(port)
    password = Path(password_file).read_text().strip()
    owner.request("/owner", status=302)
    login_csrf = re.search(rb'name="login_csrf" value="([a-f0-9]+)"', owner.request("/login"))[1].decode()
    owner.request("/login", form=dict(login_csrf=login_csrf, username=owner_user, password=password), status=302, location="/owner")
    csrf = owner_csrf(owner)
    suffix = secrets.token_hex(4)
    slugs = [f"orchard-{suffix}", f"copper-{suffix}"]
    for slug, kind in zip(slugs, ["restaurant", "chain"]):
        owner.request("/owner/create", form=dict(csrf=csrf, slug=slug, name=f"Synthetic {slug}", kind=kind), status=302)
    subprocess.run(["php", "scripts/provision_tenants.php"], check=True)
    first, second = [activate_and_invite(owner, slug, csrf, port) for slug in slugs]
    id_a, web_a, mobile_a, pass_a = first
    id_b, web_b, mobile_b, pass_b = second
    slug_a, slug_b = slugs
    token_a = login(web_a, mobile_a, slug_a, pass_a)
    token_b = login(web_b, mobile_b, slug_b, pass_b)
    print("PASS owner creation, provisioning, activation, invitation and web/mobile login")
    subprocess.run(["php", "tests/resto_db_isolation.php", *slugs], check=True)

    brand_form = {"csrf": csrf, "id": id_a, "name": f"Synthetic {slug_a} custom",
                  "primary": "#602849", "accent": "#c49276"}
    boundary = "resto-smoke-boundary"
    upload = b"".join(
        f'--{boundary}\r\nContent-Disposition: form-data; name="{key}"\r\n\r\n{value}\r\n'.encode()
        for key, value in brand_form.items()
    )
    upload += (f'--{boundary}\r\nContent-Disposition: form-data; name="logo"; filename="logo.png"\r\n'
               f'Content-Type: image/png\r\n\r\n'.encode() + PNG + f'\r\n--{boundary}--\r\n'.encode())
    owner.request("/owner/brand", body=upload, headers={"Content-Type": f"multipart/form-data; boundary={boundary}"}, status=302)
    assert b"#602849" in web_a.request("/dashboard")
    assert b"#602849" not in web_b.request("/dashboard")
    assert web_a.request(f"/brand/{slug_a}").startswith(b"\x89PNG")
    guest = Client(port)
    booking_a = guest.request(f"/book?org={slug_a}")
    guest.request(f"/book?org={slug_b}")
    assert f'action="/book?org={slug_a}"'.encode() in booking_a
    guest.request("/book", status=403)
    scope_a = re.search(rb'name="resto-store-scope" content="([^"]+)"', web_a.request("/dashboard"))[1].decode()
    web_b.request("/reports/sales", headers={"X-Resto-Session-Scope": scope_a}, status=403)
    assert mobile_a.request("/api/permissions", token=token_a)["organization"]["accent"] == "#c49276"
    print("PASS organization name, logo and color settings")

    web_a.request("/admin/branches", form=dict(name="Synthetic Second Branch", address="", phone=""), status=302)
    assert b"Synthetic Second Branch" in web_a.request("/admin/branches")
    assert b"Synthetic Second Branch" not in web_b.request("/admin/branches")
    print("PASS branches belong to their organization")

    label_a, label_b = f"Orchard Dish {suffix}", f"Copper Dish {suffix}"
    item_a = add_menu(mobile_a, token_a, label_a, 6100)
    item_b = add_menu(mobile_b, token_b, label_b, 7300)
    cashier_a = staff_session(web_a, port, slug_a, "cashier", 8)
    cashier_b = staff_session(web_b, port, slug_b, "cashier", 8)
    kitchen_a = staff_session(web_a, port, slug_a, "kitchen", 9)
    kitchen_b = staff_session(web_b, port, slug_b, "kitchen", 9)
    cashier_a.request("/kitchen/data", status=403)
    kitchen_a.request("/pos", status=403)
    order_a = add_order(cashier_a, item_a, 6100)
    order_b = add_order(cashier_b, item_b, 7300)
    assert order_a == order_b, "The fixtures should have colliding local order IDs"
    extra_b = add_order(web_b, item_b, 7300)
    for web, mobile, slug, other, token, order, label, other_label, total, count in [
        (web_a, mobile_a, slug_a, slug_b, token_a, order_a, label_a, label_b, 6100, 1),
        (web_b, mobile_b, slug_b, slug_a, token_b, order_b, label_b, label_a, 14600, 2),
    ]:
        html = web.request(f"/orders/{order}")
        assert label.encode() in html and other_label.encode() not in html
        web.request(f"/orders/{order}?org={other}", status=403)
        assert label in json.dumps(mobile.request(f"/api/orders/{order}", token=token))
        mobile.request(f"/api/orders/{order}?org={other}", token=token, status=401)
        report = web.request("/reports/sales")
        assert label.encode() in report and other_label.encode() not in report
        web.request(f"/reports/sales?org={other}", status=403)
        summary = mobile.request("/api/reports/sales", token=token)["data"]["summary"]
        assert int(summary["orders_count"]) == count and float(summary["total_sales"]) == total
        mobile.request(f"/api/reports/sales?org={other}", token=token, status=401)
    web_a.request(f"/orders/{extra_b}", status=404)
    mobile_a.request(f"/api/orders/{extra_b}", token=token_a, status=404)
    mobile_a.request("/api/login", data=dict(org=slug_b, username="manager", password=pass_a), status=401)
    mobile_b.request("/api/login", data=dict(org=slug_a, username="manager", password=pass_b), status=401)
    bridge = Client(port)
    bridge.request("/mobile/web-auth", form=dict(token=token_a, redirect="/orders"), status=302)
    bridge.request(f"/orders/{order_a}?org={slug_b}", status=403)
    bridge.request("/mobile/web-auth", form=dict(token=token_b, redirect="/orders"), status=403)
    assert label_a.encode() in bridge.request(f"/orders/{order_a}")
    owner.request("/orders", status=302)
    web_a.request("/owner/status", form=dict(csrf=csrf, id=id_b, status="suspended"), status=403)
    print("PASS two-way orders and reports isolation, colliding IDs, WebView and owner session separation")

    def find_photo(client, token, slug):
        menu = json.dumps(client.request("/api/menu", token=token))
        return re.search(rf"/uploads/{slug}/menu_items/[\w.-]+\.png", menu)[0]

    image_a, image_b = find_photo(mobile_a, token_a, slug_a), find_photo(mobile_b, token_b, slug_b)
    for web, mobile, token, own, other in [
        (web_a, mobile_a, token_a, image_a, image_b), (web_b, mobile_b, token_b, image_b, image_a)
    ]:
        assert web.request(own) == PNG
        assert mobile.request(own, token=token) == PNG
        web.request(other, status=404)
        mobile.request(other, token=token, status=404)
    Client(port).request(image_b, status=403)
    print("PASS two-way attachment isolation and unauthenticated denial")

    finish_order(kitchen_a, cashier_a, order_a, 6100, label_a)
    finish_order(kitchen_b, cashier_b, order_b, 7300, label_b)
    for mobile, token, order in [(mobile_a, token_a, order_a), (mobile_b, token_b, order_b)]:
        result = json.dumps(mobile.request(f"/api/orders/{order}", token=token))
        assert '"completed"' in result and '"paid"' in result
    print("PASS checkout, kitchen, payment and close in both organizations")

    owner.request("/owner/status", form=dict(csrf=csrf, id=id_a, status="suspended"), status=302)
    web_a.request(f"/orders/{order_a}", status=302)
    mobile_a.request("/api/orders", token=token_a, status=401)
    assert mobile_b.request("/api/orders", token=token_b)
    owner.request("/owner/status", form=dict(csrf=csrf, id=id_a, status="active"), status=302)
    mobile_a.request("/api/orders", token=token_a, status=401)
    assert login(web_a, mobile_a, slug_a, pass_a)
    print("PASS suspension, reactivation and old-session invalidation")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=8186)
    parser.add_argument("--owner", default="resto_owner")
    parser.add_argument("--password-file", required=True)
    args = parser.parse_args()
    run(args.port, args.owner, args.password_file)
