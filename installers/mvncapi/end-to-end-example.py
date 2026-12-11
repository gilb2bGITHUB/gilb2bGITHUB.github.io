"""
End-to-end mvncapi (Intel Movidius NCSDK v2) example.
NRL-2026-0518-006-MVNC-INFERENCE — strictly additive, host-side reference.

Pipeline:
    enumerate_devices → Device → open
        → Graph → allocate_with_fifos(in_fifo, out_fifo)
            → queue_inference_with_fifo_elem
                → read_elem
            → fifo.destroy / graph.destroy
        → device.close / device.destroy

Run on a Linux host (Ubuntu 16.04/18.04) with NCSDK v2 installed:

    git clone -b ncsdk2 http://github.com/Movidius/ncsdk && cd ncsdk && make install
    mvNCCompile inception-v1.meta -s 12 -in=input -on=InceptionV1/Logits/Predictions
    python3 end-to-end-example.py --graph ./graph --image ./img.jpg
"""
from __future__ import annotations

import argparse
import sys
import time
from typing import Tuple

import numpy as np

try:
    from mvnc import mvncapi
except ImportError:
    print("ERROR: mvncapi not installed. Install NCSDK v2 first.", file=sys.stderr)
    sys.exit(2)

from fifo_helpers import (
    allocate_graph_with_default_fifos,
    fifo_fill_levels,
    destroy_pipeline,
)


def load_image(path: str, h: int, w: int) -> np.ndarray:
    """Load + resize an image into a [h, w, 3] FP32 HWC tensor in [0, 1]."""
    import cv2  # optional; required only when --image is used
    img = cv2.imread(path)
    if img is None:
        raise FileNotFoundError(f"cannot read image: {path}")
    img = cv2.resize(img, (w, h))
    img = img.astype(np.float32) / 255.0
    return img


def synth_tensor(h: int, w: int, c: int = 3) -> np.ndarray:
    """Generate a deterministic FP32 tensor for smoke tests."""
    rng = np.random.default_rng(42)
    return rng.random((h, w, c), dtype=np.float32)


def run_inference(graph_path: str, tensor: np.ndarray) -> Tuple[np.ndarray, dict]:
    timings = {}
    t0 = time.perf_counter()

    devices = mvncapi.enumerate_devices()
    if not devices:
        raise RuntimeError("No Movidius neural compute devices detected.")

    device = mvncapi.Device(devices[0])
    device.open()
    timings["device_open_ms"] = (time.perf_counter() - t0) * 1000

    with open(graph_path, "rb") as f:
        graph_buf = f.read()

    graph = mvncapi.Graph("graph1")
    t1 = time.perf_counter()
    input_fifo, output_fifo = allocate_graph_with_default_fifos(graph, device, graph_buf)
    timings["graph_alloc_ms"] = (time.perf_counter() - t1) * 1000

    # mvncapi expects float32 (or float16 if FIFO configured); tensor must be contiguous
    payload = np.ascontiguousarray(tensor.astype(np.float32))

    t2 = time.perf_counter()
    graph.queue_inference_with_fifo_elem(input_fifo, output_fifo, payload, "user_object")
    output, user_obj = output_fifo.read_elem()
    timings["inference_ms"] = (time.perf_counter() - t2) * 1000
    timings["fifo_levels"] = fifo_fill_levels(input_fifo, output_fifo)
    timings["user_object"] = user_obj

    destroy_pipeline(input_fifo, output_fifo, graph, device)
    timings["total_ms"] = (time.perf_counter() - t0) * 1000
    return np.asarray(output), timings


def main() -> int:
    ap = argparse.ArgumentParser(description="mvncapi end-to-end example")
    ap.add_argument("--graph", required=True, help="path to mvNCCompile-produced graph file")
    ap.add_argument("--image", default=None, help="optional image path (uses cv2 if provided)")
    ap.add_argument("--h", type=int, default=224)
    ap.add_argument("--w", type=int, default=224)
    args = ap.parse_args()

    tensor = load_image(args.image, args.h, args.w) if args.image else synth_tensor(args.h, args.w)
    output, timings = run_inference(args.graph, tensor)

    print(f"Output shape: {output.shape}")
    print(f"Top-5 indices: {np.argsort(-output.flatten())[:5].tolist()}")
    for k, v in timings.items():
        print(f"  {k}: {v}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
