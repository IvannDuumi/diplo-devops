"""API de stock: productos, entradas, ventas y alertas de faltantes.

Los datos viven en memoria: se reinician con la app. Alcanza para la demo.
"""

import os
from threading import Lock

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

app = FastAPI(title="MiStock 13:41", version=os.getenv("APP_VERSION", "dev"))

productos: dict[str, dict] = {}
candado = Lock()  # evita que dos ventas simultáneas dejen el stock en negativo


class Producto(BaseModel):
    codigo: str = Field(min_length=1, examples=["YER-01"])
    nombre: str = Field(min_length=1, examples=["Yerba 1 kg"])
    cantidad: int = Field(ge=0, examples=[20])
    minimo: int = Field(ge=0, examples=[5])


class Cambios(BaseModel):
    nombre: str = Field(min_length=1, examples=["Yerba 1 kg suave"])
    minimo: int = Field(ge=0, examples=[8])


class Movimiento(BaseModel):
    cantidad: int = Field(gt=0, examples=[3])


def buscar(codigo: str) -> dict:
    if codigo not in productos:
        raise HTTPException(404, "El producto no existe")
    return productos[codigo]


@app.get("/health")
def health():
    return {"estado": "ok", "version": app.version}


@app.get("/productos")
def listar():
    return list(productos.values())


@app.post("/productos", status_code=201)
def crear(producto: Producto):
    with candado:
        if producto.codigo in productos:
            raise HTTPException(409, "Ya existe un producto con ese código")
        productos[producto.codigo] = producto.model_dump()
        return productos[producto.codigo]


@app.get("/productos/{codigo}")
def ver(codigo: str):
    return buscar(codigo)


@app.put("/productos/{codigo}")
def modificar(codigo: str, cambios: Cambios):
    """Cambia nombre y mínimo. El stock solo cambia con entradas y ventas."""
    with candado:
        producto = buscar(codigo)
        producto.update(cambios.model_dump())
        return producto


@app.delete("/productos/{codigo}", status_code=204)
def borrar(codigo: str):
    with candado:
        buscar(codigo)
        del productos[codigo]


@app.post("/productos/{codigo}/entrada")
def entrada(codigo: str, movimiento: Movimiento):
    with candado:
        producto = buscar(codigo)
        producto["cantidad"] += movimiento.cantidad
        return producto


@app.post("/productos/{codigo}/venta")
def venta(codigo: str, movimiento: Movimiento):
    with candado:
        producto = buscar(codigo)
        if movimiento.cantidad > producto["cantidad"]:
            raise HTTPException(409, "No hay stock suficiente")
        producto["cantidad"] -= movimiento.cantidad
        return producto


@app.get("/alertas")
def alertas():
    """Productos que llegaron al mínimo o están por debajo."""
    return [p for p in productos.values() if p["cantidad"] <= p["minimo"]]
