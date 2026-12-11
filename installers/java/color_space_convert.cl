// ═══════════════════════════════════════════════════════════
//  OpenCL Compute Kernel — Color Space Conversion
//  NV12 ↔ RGBA / NV12 ↔ P010 / BT.601 ↔ BT.709
//  GAP: GPU-Accelerated Color Pipeline Module
// ═══════════════════════════════════════════════════════════

// BT.709 conversion matrix (HD content)
// Y  =  0.2126 R + 0.7152 G + 0.0722 B
// Cb = -0.1146 R - 0.3854 G + 0.5000 B + 128
// Cr =  0.5000 R - 0.4542 G - 0.0458 B + 128

__kernel void nv12_to_rgba(
    __read_only image2d_t srcY,
    __read_only image2d_t srcUV,
    __write_only image2d_t dstRGBA,
    int width,
    int height)
{
    const sampler_t sampler = CLK_NORMALIZED_COORDS_FALSE |
                               CLK_ADDRESS_CLAMP_TO_EDGE |
                               CLK_FILTER_NEAREST;
    
    int x = get_global_id(0);
    int y = get_global_id(1);
    
    if (x < width && y < height) {
        float Y  = read_imagef(srcY, sampler, (int2)(x, y)).x;
        float4 uv = read_imagef(srcUV, sampler, (int2)(x / 2, y / 2));
        float U = uv.x - 0.5f;
        float V = uv.y - 0.5f;
        
        // BT.709 YUV → RGB
        float R = Y + 1.5748f * V;
        float G = Y - 0.1873f * U - 0.4681f * V;
        float B = Y + 1.8556f * U;
        
        write_imagef(dstRGBA, (int2)(x, y),
                     (float4)(clamp(R, 0.0f, 1.0f),
                              clamp(G, 0.0f, 1.0f),
                              clamp(B, 0.0f, 1.0f),
                              1.0f));
    }
}

__kernel void rgba_to_nv12_Y(
    __read_only image2d_t srcRGBA,
    __write_only image2d_t dstY,
    int width,
    int height)
{
    const sampler_t sampler = CLK_NORMALIZED_COORDS_FALSE |
                               CLK_ADDRESS_CLAMP |
                               CLK_FILTER_NEAREST;
    
    int x = get_global_id(0);
    int y = get_global_id(1);
    
    if (x < width && y < height) {
        float4 rgba = read_imagef(srcRGBA, sampler, (int2)(x, y));
        float Y = 0.2126f * rgba.x + 0.7152f * rgba.y + 0.0722f * rgba.z;
        write_imagef(dstY, (int2)(x, y), (float4)(clamp(Y, 0.0f, 1.0f), 0, 0, 1));
    }
}

__kernel void rgba_to_nv12_UV(
    __read_only image2d_t srcRGBA,
    __write_only image2d_t dstUV,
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
        // Sample 2x2 block and average
        float4 p00 = read_imagef(srcRGBA, sampler, (int2)(x*2,   y*2));
        float4 p10 = read_imagef(srcRGBA, sampler, (int2)(x*2+1, y*2));
        float4 p01 = read_imagef(srcRGBA, sampler, (int2)(x*2,   y*2+1));
        float4 p11 = read_imagef(srcRGBA, sampler, (int2)(x*2+1, y*2+1));
        float4 avg = (p00 + p10 + p01 + p11) * 0.25f;
        
        float U = -0.1146f * avg.x - 0.3854f * avg.y + 0.5f * avg.z + 0.5f;
        float V =  0.5f * avg.x - 0.4542f * avg.y - 0.0458f * avg.z + 0.5f;
        
        write_imagef(dstUV, (int2)(x, y),
                     (float4)(clamp(U, 0.0f, 1.0f),
                              clamp(V, 0.0f, 1.0f), 0, 1));
    }
}
