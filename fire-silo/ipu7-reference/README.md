# Intel IPU7 Driver — Reference Material (NRL-2026-1004-IPU7)

Reference-only copy of Intel's GPL-2.0 Linux IPU7 camera driver files supplied by the Creator. Not built, loaded, or executed by Ai Swami.

- Chip: 7th-gen Intel Image Processing Unit (camera capture / image processing). PCI ids (vendor 0x8086): 0x645d IPU7, 0xb05d IPU7.5 (PTL), 0xd719 IPU8.
- Firmware: intel/ipu/ipu7_fw.bin, ipu7ptl_fw.bin, ipu8_fw.bin.
- Modules: intel_ipu7, intel_ipu7_isys, intel_ipu7_psys.
- Scope rule: IPU = imaging/vision preprocessing only; never causal-model training.

## Contents
- `source/` — core (ipu7.c/.h), boot, buttress registers, CPD firmware parser, DMA, syscom queues, ISYS + firmware ISYS, PSYS config ABI, Kconfig, Makefile. `Chain1.cdf` is an empty Quartus JTAG chain (no devices).
- `patches/` — kernel patches: IPU7 Kconfig/Makefile hook, snoop cache-line fix, LT6911GXD HDMI→MIPI bridge support, INT3472, ipu-bridge CPHY support.

## Known gaps (not uploaded)
ipu7-bus, ipu7-mmu, ipu7-buttress.c, ipu7-isys-csi2/phy/video/queue/subdev, psys/, most abi/ headers, firmware binaries. The set cannot build as-is.

## Linked feature
The PC service (`AiSwami-PC-Service-Standalone.ps1` ≥ 0.5.0) reports `ipu7` in `/hardware` on Linux (run with `pwsh`): presence by PCI id scan, variant, driver loaded, firmware present. On Windows it reports `checked:false`.

## Linked: virtual camera (NRL-2026-1004-VCAM)
`src/lib/virtual-camera-cv-pipeline.ts` simulates this camera (formats/bpp, 16 streams, frame limits, Bayer capture) for masking, matching and advisory generation hints. Added source: isys-csi2, csi2-regs, csi-phy, isys-queue, isys-subdev.
