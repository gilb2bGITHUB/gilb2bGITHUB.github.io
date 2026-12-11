# mvncapi Reference Pipeline — NRL-2026-0518-006-MVNC-INFERENCE

Strictly additive host-side companion for the `mvnc-inference` edge function.
Nothing in the existing virtual NCS2/NCS1 fabric, OpenVINO relay, or DPU mesh
is replaced — this folder is a drop-in real-hardware path.

## Files
- `fifo_helpers.py` — `allocate_graph_with_fifos`, `fifo_fill_levels`, `destroy_pipeline`.
- `end-to-end-example.py` — enumerate → open → allocate → queue → read → destroy.
- `inference_server.py` — FastAPI host exposing the contract consumed by
  `supabase/functions/mvnc-inference/index.ts`.

## Setup (Ubuntu 16.04 / 18.04)
```bash
git clone -b ncsdk2 http://github.com/Movidius/ncsdk && cd ncsdk && make install
mvNCCompile inception-v1.meta -s 12 -in=input -on=InceptionV1/Logits/Predictions
pip install fastapi uvicorn numpy opencv-python
python3 inference_server.py --graph ./graph --port 8081
```

Then in Lovable Cloud set secrets:
```
MVNC_HOST_URL    = http://<your-host>:8081
MVNC_HOST_TOKEN  = <optional-bearer>     # passed as Authorization: Bearer …
```

Stub fallback returns deterministic softmax output when secrets are absent.
