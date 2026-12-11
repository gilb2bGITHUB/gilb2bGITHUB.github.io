"""
Host-side reference HTTP server for the `mvnc-inference` edge function relay.
NRL-2026-0518-006-MVNC-INFERENCE — strictly additive companion.

Exposes the contract expected by `supabase/functions/mvnc-inference/index.ts`:
    GET  /v1/mvnc/health    → { ok: true, devices: int }
    GET  /v1/mvnc/devices   → { devices: [{id, name}] }
    POST /v1/mvnc/infer     → { output, output_shape, dtype, timing_ms, fifo_levels, user_object }

Wire by setting Supabase secrets:
    MVNC_HOST_URL=http://<your-host>:8081
    MVNC_HOST_TOKEN=<optional-bearer>

Run:
    pip install fastapi uvicorn numpy
    python3 inference_server.py --graph ./graph --port 8081
"""
from __future__ import annotations

import argparse
import base64
import io
import os
import time
from typing import Optional, List

import numpy as np
from fastapi import FastAPI, HTTPException, Header
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
import uvicorn

from mvnc import mvncapi
from fifo_helpers import (
    allocate_graph_with_fifos,
    fifo_fill_levels,
    destroy_pipeline,
)


class FifoCfg(BaseModel):
    input_type: Optional[str] = "HOST_WO"
    input_data_type: Optional[str] = "FP32"
    input_num_elem: Optional[int] = 2
    output_type: Optional[str] = "HOST_RO"
    output_data_type: Optional[str] = "FP32"
    output_num_elem: Optional[int] = 2


class InferBody(BaseModel):
    graph: str = "default"
    shape: List[int] = Field(..., min_items=4, max_items=4)
    dtype: str = "FP32"
    tensor: Optional[List[float]] = None
    image_b64: Optional[str] = None
    fifo: Optional[FifoCfg] = None
    user_object: Optional[str] = None


def _dtype_enum(name: str) -> int:
    return mvncapi.FifoDataType.FP16 if name.upper() == "FP16" else mvncapi.FifoDataType.FP32


def build_app(graph_path: str, bearer: Optional[str]) -> FastAPI:
    app = FastAPI(title="mvnc-inference host", version="1.0.0")
    app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

    with open(graph_path, "rb") as f:
        graph_buf = f.read()

    def _auth(authorization: Optional[str]) -> None:
        if bearer and authorization != f"Bearer {bearer}":
            raise HTTPException(401, "Unauthorized")

    @app.get("/v1/mvnc/health")
    def health(authorization: Optional[str] = Header(None)):
        _auth(authorization)
        return {"ok": True, "devices": len(mvncapi.enumerate_devices())}

    @app.get("/v1/mvnc/devices")
    def devices(authorization: Optional[str] = Header(None)):
        _auth(authorization)
        ids = mvncapi.enumerate_devices()
        return {"devices": [{"id": str(i), "name": f"ncs2-{i}"} for i, _ in enumerate(ids)]}

    @app.post("/v1/mvnc/infer")
    def infer(body: InferBody, authorization: Optional[str] = Header(None)):
        _auth(authorization)
        t_start = time.perf_counter()

        n, c, h, w = body.shape
        if n != 1:
            raise HTTPException(400, "batch (n) must be 1")
        if c not in (1, 3, 4):
            raise HTTPException(400, f"channels must be 1/3/4 (got {c})")

        # Build tensor
        if body.tensor is not None:
            expected = n * c * h * w
            if len(body.tensor) != expected:
                raise HTTPException(400, f"tensor length {len(body.tensor)} != n*c*h*w={expected}")
            tensor = np.asarray(body.tensor, dtype=np.float32).reshape(h, w, c)
        elif body.image_b64:
            import cv2
            raw = base64.b64decode(body.image_b64)
            arr = np.frombuffer(raw, dtype=np.uint8)
            img = cv2.imdecode(arr, cv2.IMREAD_COLOR)
            if img is None:
                raise HTTPException(400, "cannot decode image_b64")
            img = cv2.resize(img, (w, h))
            tensor = img.astype(np.float32) / 255.0
        else:
            raise HTTPException(400, "either tensor or image_b64 required")

        # Open device + allocate graph
        ids = mvncapi.enumerate_devices()
        if not ids:
            raise HTTPException(503, "no neural compute devices detected")
        device = mvncapi.Device(ids[0])
        device.open()

        graph = mvncapi.Graph(body.graph)
        fifo_cfg = body.fifo or FifoCfg()
        input_fifo, output_fifo = allocate_graph_with_fifos(
            graph, device, graph_buf,
            input_fifo_data_type=_dtype_enum(fifo_cfg.input_data_type or "FP32"),
            input_fifo_num_elem=fifo_cfg.input_num_elem or 2,
            output_fifo_data_type=_dtype_enum(fifo_cfg.output_data_type or "FP32"),
            output_fifo_num_elem=fifo_cfg.output_num_elem or 2,
        )

        t_inf = time.perf_counter()
        graph.queue_inference_with_fifo_elem(
            input_fifo, output_fifo,
            np.ascontiguousarray(tensor.astype(np.float32)),
            body.user_object or "user_object",
        )
        output, user_obj = output_fifo.read_elem()
        inf_ms = (time.perf_counter() - t_inf) * 1000
        levels = fifo_fill_levels(input_fifo, output_fifo)

        destroy_pipeline(input_fifo, output_fifo, graph, device)
        out_arr = np.asarray(output).flatten()

        return {
            "output": out_arr.tolist(),
            "output_shape": list(out_arr.shape),
            "dtype": body.dtype,
            "timing_ms": {
                "inference": round(inf_ms, 3),
                "total": round((time.perf_counter() - t_start) * 1000, 3),
            },
            "fifo_levels": levels,
            "user_object": user_obj,
        }

    return app


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--graph", required=True)
    ap.add_argument("--port", type=int, default=8081)
    ap.add_argument("--host", default="0.0.0.0")
    args = ap.parse_args()
    bearer = os.environ.get("MVNC_HOST_TOKEN")
    app = build_app(args.graph, bearer)
    uvicorn.run(app, host=args.host, port=args.port)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
