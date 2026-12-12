"""Run against a private Resto staging instance with the two shared-schema fixtures."""
import argparse
import json
from pathlib import Path
import re

from resto_platform_smoke import Client, add_menu, add_order, finish_order, PNG


def run(port, owner_password, orchard_password, copper_password):
    owner = Client(port)
    token = re.search(rb'name="login_csrf" value="([^"]+)"', owner.request("/login"))[1].decode()
    owner.request("/login", form={
        "username": "resto_owner", "password": owner_password, "login_csrf": token,
    }, status=302, location="/owner")
    owner_page = owner.request("/owner")
    assert b"orchard" in owner_page and b"copper" in owner_page

    fixtures = {}
    for slug, password, total, count in [
        ("orchard", orchard_password, 6100, 1),
        ("copper", copper_password, 14600, 2),
    ]:
        web, mobile = Client(port), Client(port)
        identity = {"username": f"manager@{slug}", "password": password}
        web.request("/login", form=identity, status=302, location="/dashboard")
        api_token = mobile.request("/api/login", data=identity)["token"]
        summary = mobile.request("/api/reports/sales", token=api_token)["data"]["summary"]
        assert float(summary["total_sales"]) == total and int(summary["orders_count"]) == count
        fixtures[slug] = web, mobile, api_token

    a, mobile_a, token_a = fixtures["orchard"]
    b, mobile_b, token_b = fixtures["copper"]
    assert b"Orchard Dish" in a.request("/orders/1") and b"Copper Dish" not in a.request("/orders/1")
    assert b"Copper Dish" in b.request("/orders/1") and b"Orchard Dish" not in b.request("/orders/1")
    a.request("/orders/2", status=404)
    mobile_a.request("/api/orders/2", token=token_a, status=404)
    a.request("/orders/1/status?org=copper", form={"status": "completed"}, status=403)
    mobile_b.request("/api/reports/sales?org=orchard", token=token_b, status=401)

    own = add_menu(mobile_a, token_a, "Shared QA Image", 8100)
    menu = json.dumps(mobile_a.request("/api/menu", token=token_a))
    images = re.findall(r"/uploads/orchard/menu_items/[\w.-]+\.png", menu)
    image = images[-1]
    assert mobile_a.request(image, token=token_a) == PNG
    b.request(image, status=404)
    mobile_b.request(image, token=token_b, status=404)
    order = add_order(a, own, 8100)
    finish_order(a, a, order, 8100, "Shared QA Image")
    summary = mobile_b.request("/api/reports/sales", token=token_b)["data"]["summary"]
    assert float(summary["total_sales"]) == 14600 and int(summary["orders_count"]) == 2
    print("PASS unified owner and employee login; separate orders, reports, writes and attachment access on one schema")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, required=True)
    parser.add_argument("--owner-password-file", required=True)
    parser.add_argument("--orchard-password-file", required=True)
    parser.add_argument("--copper-password-file", required=True)
    args = parser.parse_args()
    run(args.port, *(Path(path).read_text().strip() for path in [
        args.owner_password_file, args.orchard_password_file, args.copper_password_file
    ]))
