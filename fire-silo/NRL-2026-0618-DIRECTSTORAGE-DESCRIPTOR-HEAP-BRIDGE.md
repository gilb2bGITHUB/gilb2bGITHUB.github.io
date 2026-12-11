# NRL-2026-0618 — DirectStorage Descriptor Heap Bridge

Status: additive, browser-safe, advisory-only.

Reference package:

```bash
dotnet add package Microsoft.Direct3D.DirectStorage --version 1.4.0-preview1-2603.504
```

Cake addin reference:

```csharp
#addin nuget:?package=Microsoft.Direct3D.DirectStorage&version=1.4.0-preview1-2603.504&prerelease
```

Native source reference: Minigraph `DynamicDescriptorHeap` by James Stanard, MIT license.

## Imprint

The Ai Swami browser runtime cannot execute native .NET/C++ Direct3D code in-process. The bridge therefore preserves the package/version, license, and descriptor-heap behavior as sandbox-safe TypeScript semantics for Game Maker / Ai Swami Remix surfaces:

- request shader-visible descriptor heaps
- retire/discard heaps behind fence values
- reuse completed retired heaps
- compute staged descriptor table size
- plan stale descriptor table copy/bind ranges
- upload a single descriptor directly into a dynamic heap slot

Runtime window surface: `window.__directStorageDescriptorHeapBridge`.

Internal Language marker: `⟦DS-Δ⟧ DStorage@1.4p ⊕ D3D12Heap ⊕ FenceReuse ⊕ DescriptorCopy ⊕ RemixBridge`.

This does not remove or replace any existing React, Vite, Edge, RTX DRM, MMU, Game Maker, or Ai Swami services.
