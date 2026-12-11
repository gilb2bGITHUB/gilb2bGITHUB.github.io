"""
mvncapi FIFO helper utilities — strictly additive.
NRL-2026-0518-006-MVNC-INFERENCE

Wraps the verbose Graph.allocate_with_fifos() / Fifo.get_option() patterns
into ergonomic helpers for the rest of the host-side pipeline.
"""
from __future__ import annotations

from typing import Tuple, Dict, Any

from mvnc import mvncapi


def allocate_graph_with_fifos(
    graph: "mvncapi.Graph",
    device: "mvncapi.Device",
    graph_buffer: bytes,
    *,
    input_fifo_type: int = mvncapi.FifoType.HOST_WO,
    input_fifo_data_type: int = mvncapi.FifoDataType.FP32,
    input_fifo_num_elem: int = 2,
    output_fifo_type: int = mvncapi.FifoType.HOST_RO,
    output_fifo_data_type: int = mvncapi.FifoDataType.FP32,
    output_fifo_num_elem: int = 2,
) -> Tuple["mvncapi.Fifo", "mvncapi.Fifo"]:
    """
    Allocate a Graph onto a Device and create input/output FIFOs with
    configurable types, data types, and queue depths.

    Defaults mirror the mvncapi documentation:
      input  → HOST_WO, FP32, 2 elements
      output → HOST_RO, FP32, 2 elements
    """
    return graph.allocate_with_fifos(
        device,
        graph_buffer,
        input_fifo_type=input_fifo_type,
        input_fifo_data_type=input_fifo_data_type,
        input_fifo_num_elem=input_fifo_num_elem,
        output_fifo_type=output_fifo_type,
        output_fifo_data_type=output_fifo_data_type,
        output_fifo_num_elem=output_fifo_num_elem,
    )


def allocate_graph_with_default_fifos(
    graph: "mvncapi.Graph",
    device: "mvncapi.Device",
    graph_buffer: bytes,
) -> Tuple["mvncapi.Fifo", "mvncapi.Fifo"]:
    """Allocate with mvncapi defaults (FP32, num_elem=2, HOST_WO / HOST_RO)."""
    return graph.allocate_with_fifos(device, graph_buffer)


def fifo_fill_levels(input_fifo: "mvncapi.Fifo", output_fifo: "mvncapi.Fifo") -> Dict[str, int]:
    """
    Expose Fifo.get_option() fill-level metrics for monitoring/back-pressure.
      input_write  → RO_WRITE_FILL_LEVEL on the input FIFO  (elements pending inference)
      output_read  → RO_READ_FILL_LEVEL  on the output FIFO (results ready to read)
    """
    return {
        "input_write": int(input_fifo.get_option(mvncapi.FifoOption.RO_WRITE_FILL_LEVEL)),
        "output_read": int(output_fifo.get_option(mvncapi.FifoOption.RO_READ_FILL_LEVEL)),
    }


def fifo_tensor_descriptors(input_fifo: "mvncapi.Fifo", output_fifo: "mvncapi.Fifo") -> Dict[str, Any]:
    """Return the graph-side TensorDescriptors for both FIFOs (n/c/h/w/dtype)."""
    in_td = input_fifo.get_option(mvncapi.FifoOption.RO_GRAPH_TENSOR_DESCRIPTOR)
    out_td = output_fifo.get_option(mvncapi.FifoOption.RO_GRAPH_TENSOR_DESCRIPTOR)
    return {
        "input":  {"n": in_td.n,  "c": in_td.c,  "h": in_td.h,  "w": in_td.w,  "dataType": in_td.dataType,  "totalSize": in_td.totalSize},
        "output": {"n": out_td.n, "c": out_td.c, "h": out_td.h, "w": out_td.w, "dataType": out_td.dataType, "totalSize": out_td.totalSize},
    }


def destroy_pipeline(
    input_fifo: "mvncapi.Fifo",
    output_fifo: "mvncapi.Fifo",
    graph: "mvncapi.Graph",
    device: "mvncapi.Device",
) -> None:
    """Tear down FIFOs → Graph → Device in the documented order, swallowing errors."""
    for closer in (
        lambda: input_fifo.destroy(),
        lambda: output_fifo.destroy(),
        lambda: graph.destroy(),
        lambda: device.close(),
        lambda: device.destroy(),
    ):
        try:
            closer()
        except Exception as e:  # noqa: BLE001
            print(f"[mvnc][destroy] warning: {e}")
