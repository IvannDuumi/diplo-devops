import pytest
from fastapi.testclient import TestClient

from app.main import app, productos

client = TestClient(app)


@pytest.fixture(autouse=True)
def con_un_producto():
    productos.clear()
    client.post(
        "/productos",
        json={"codigo": "YER-01", "nombre": "Yerba", "cantidad": 10, "minimo": 3},
    )


def test_health():
    assert client.get("/health").json()["estado"] == "ok"


def test_crear_y_listar():
    assert [p["codigo"] for p in client.get("/productos").json()] == ["YER-01"]


def test_no_permite_codigo_repetido():
    r = client.post(
        "/productos",
        json={"codigo": "YER-01", "nombre": "Otra", "cantidad": 1, "minimo": 1},
    )
    assert r.status_code == 409


def test_ver_un_producto():
    assert client.get("/productos/YER-01").json()["nombre"] == "Yerba"


def test_modificar_no_toca_el_stock():
    r = client.put("/productos/YER-01", json={"nombre": "Yerba suave", "minimo": 8})
    assert r.json() == {
        "codigo": "YER-01",
        "nombre": "Yerba suave",
        "cantidad": 10,
        "minimo": 8,
    }


def test_borrar():
    assert client.delete("/productos/YER-01").status_code == 204
    assert client.get("/productos/YER-01").status_code == 404


def test_entrada_suma_stock():
    r = client.post("/productos/YER-01/entrada", json={"cantidad": 5})
    assert r.json()["cantidad"] == 15


def test_venta_resta_stock():
    r = client.post("/productos/YER-01/venta", json={"cantidad": 4})
    assert r.json()["cantidad"] == 6


def test_no_vende_mas_de_lo_que_hay():
    r = client.post("/productos/YER-01/venta", json={"cantidad": 11})
    assert r.status_code == 409
    assert client.get("/productos").json()[0]["cantidad"] == 10


def test_no_acepta_cantidades_negativas():
    r = client.post("/productos/YER-01/venta", json={"cantidad": -5})
    assert r.status_code == 422


def test_producto_inexistente():
    r = client.post("/productos/NADA/venta", json={"cantidad": 1})
    assert r.status_code == 404


def test_alerta_cuando_llega_al_minimo():
    assert client.get("/alertas").json() == []
    client.post("/productos/YER-01/venta", json={"cantidad": 7})
    assert [p["codigo"] for p in client.get("/alertas").json()] == ["YER-01"]
