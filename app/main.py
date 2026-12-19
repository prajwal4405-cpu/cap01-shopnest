"""ShopNest order-status service (Capstone 01). Learners do not modify this file."""
import os
import re
import threading
import time

import jwt
from fastapi import Header, Request
from fastapi.responses import JSONResponse

from platform_lib import SecretError, create_app, load_secret, log, seeded_random

STATUSES = ["PLACED", "PACKED", "SHIPPED", "DELIVERED"]
CARRIERS = ["BlueDart", "Delhivery", "DTDC", "Ecom Express"]
ORDER_RE = re.compile(r"^O-\d{4,6}$")


def build_orders():
    r = seeded_random()
    orders = {}
    for i in range(200):
        oid = f"O-{5001 + i}"
        cust = f"C-{1001 + (i % 20)}"
        orders[oid] = {"orderId": oid, "customerId": cust, "status": r.choice(STATUSES),
                       "carrier": r.choice(CARRIERS), "eta": f"2027-01-{r.randint(1, 28):02d}",
                       "updatedAt": f"2026-12-{r.randint(1, 28):02d}T{r.randint(0, 23):02d}:00:00Z"}
    return orders


ORDERS = build_orders()
STATE = {"key": None, "error": None}


def _load_key():
    try:
        STATE["key"] = load_secret(os.getenv("SIGNING_KEY_SOURCE", ""))
        if STATE["error"]:
            log(event="key_restored")
        STATE["error"] = None
    except SecretError as ex:
        if STATE["error"] != str(ex):
            log("ERROR", event="KEY_UNAVAILABLE", detail=str(ex))
        STATE["key"], STATE["error"] = None, str(ex)


def _refresh_loop():
    while True:
        time.sleep(int(os.getenv("KEY_REFRESH_SECONDS", "30")))
        _load_key()


_load_key()
threading.Thread(target=_refresh_loop, daemon=True).start()

app = create_app("shopnest-orders", ready_check=lambda: (STATE["key"] is not None,
                                                          {"signing_key": "loaded" if STATE["key"] else "unavailable"}))


def _auth(authorization: str | None):
    if STATE["key"] is None:
        return None, JSONResponse({"code": "KEY_UNAVAILABLE"}, status_code=503)
    if not authorization or not authorization.lower().startswith("bearer "):
        return None, JSONResponse({"code": "UNAUTHENTICATED"}, status_code=401)
    try:
        claims = jwt.decode(authorization[7:], STATE["key"], algorithms=["HS256"], options={"require": ["exp", "sub"]})
        return claims, None
    except jwt.PyJWTError:
        return None, JSONResponse({"code": "INVALID_TOKEN"}, status_code=401)


@app.get("/orders/{order_id}")
def get_order(order_id: str, request: Request, authorization: str | None = Header(default=None)):
    claims, err = _auth(authorization)
    if err:
        return err
    if not ORDER_RE.match(order_id):
        return JSONResponse({"code": "INVALID_ORDER_ID"}, status_code=400)
    order = ORDERS.get(order_id)
    if order is None or (claims.get("role") != "support" and order["customerId"] != claims["sub"]):
        if order is not None:
            log("WARN", event="idor_probe", caller=claims["sub"], order_id=order_id, correlation_id=request.state.cid)
        return JSONResponse({"code": "NOT_FOUND"}, status_code=404)
    return order


@app.get("/customers/{customer_id}/orders")
def customer_orders(customer_id: str, limit: int = 5, authorization: str | None = Header(default=None)):
    claims, err = _auth(authorization)
    if err:
        return err
    if claims.get("role") != "support":
        return JSONResponse({"code": "FORBIDDEN"}, status_code=403)
    rows = sorted((o for o in ORDERS.values() if o["customerId"] == customer_id), key=lambda o: o["updatedAt"], reverse=True)
    return {"customerId": customer_id, "orders": rows[: max(1, min(limit, 20))]}
