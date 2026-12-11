// ═══════════════════════════════════════════════════════════
//  OpenCL Compute Kernel — NV12 Surface Copy & Conversion
//  D3D11/VA-API Shared Surface ↔ OpenCL Image2D Bridge
//  GAP: Push-Pull Surface Transfer Module
// ═══════════════════════════════════════════════════════════

// Zero-copy surface acquire from D3D11 shared texture
// Uses cl_intel_d3d11_nv12_media_sharing extension
// Surface flow: ID3D11Texture2D → clCreateFromD3D11Texture2DNV12 → cl_mem

__kernel void nv12_copy_Y(
    __read_only image2d_t src,
    __write_only image2d_t dst,
    int width,
    int height)
{
    const sampler_t sampler = CLK_NORMALIZED_COORDS_FALSE |
                               CLK_ADDRESS_CLAMP |
                               CLK_FILTER_NEAREST;
    
    int x = get_global_id(0);
    int y = get_global_id(1);
    
    if (x < width && y < height) {
        float4 pixel = read_imagef(src, sampler, (int2)(x, y));
        write_imagef(dst, (int2)(x, y), pixel);
    }
}

__kernel void nv12_copy_UV(
    __read_only image2d_t src,
    __write_only image2d_t dst,
    int width,
    int height)
{
    const sampler_t sampler = CLK_NORMALIZED_COORDS_FALSE |
                               CLK_ADDRESS_CLAMP |
                               CLK_FILTER_NEAREST;
    
    int x = get_global_id(0);
    int y = get_global_id(1);
    
    int uvW = width / 2;
    int uvH = height / 2;
    
    if (x < uvW && y < uvH) {
        float4 pixel = read_imagef(src, sampler, (int2)(x, y));
        write_imagef(dst, (int2)(x, y), pixel);
    }
}

// Pitch-aligned buffer copy for non-shared surfaces
__kernel void nv12_buffer_copy(
    __global const uchar* src,
    __global uchar* dst,
    int srcPitch,
    int dstPitch,
    int width,
    int height)
{
    int x = get_global_id(0);
    int y = get_global_id(1);
    
    if (x < width && y < height) {
        dst[y * dstPitch + x] = src[y * srcPitch + x];
    }
}
