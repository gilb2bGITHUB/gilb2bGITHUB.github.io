// ═══════════════════════════════════════════════════════════
//  OpenCL Compute Kernel — 180° Surface Rotation
//  Intel Media SDK GPU Plugin | MFX/OpenCL Execution Chain
//  Integration: GAP Push-Pull Pipeline
// ═══════════════════════════════════════════════════════════

// Kernel: Rotate NV12 Y-plane 180 degrees
// Input:  NV12 Y-plane (uint8, WxH)
// Output: Rotated Y-plane (uint8, WxH)
__kernel void rotate180_Y(
    __read_only image2d_t srcY,
    __write_only image2d_t dstY,
    int width,
    int height)
{
    const sampler_t sampler = CLK_NORMALIZED_COORDS_FALSE |
                               CLK_ADDRESS_CLAMP_TO_EDGE |
                               CLK_FILTER_NEAREST;
    
    int x = get_global_id(0);
    int y = get_global_id(1);
    
    if (x < width && y < height) {
        int2 srcCoord = (int2)(width - 1 - x, height - 1 - y);
        float4 pixel = read_imagef(srcY, sampler, srcCoord);
        write_imagef(dstY, (int2)(x, y), pixel);
    }
}

// Kernel: Rotate NV12 UV-plane 180 degrees (interleaved U/V)
__kernel void rotate180_UV(
    __read_only image2d_t srcUV,
    __write_only image2d_t dstUV,
    int width,
    int height)
{
    const sampler_t sampler = CLK_NORMALIZED_COORDS_FALSE |
                               CLK_ADDRESS_CLAMP_TO_EDGE |
                               CLK_FILTER_NEAREST;
    
    int x = get_global_id(0);
    int y = get_global_id(1);
    
    int uvWidth = width / 2;
    int uvHeight = height / 2;
    
    if (x < uvWidth && y < uvHeight) {
        int2 srcCoord = (int2)(uvWidth - 1 - x, uvHeight - 1 - y);
        float4 pixel = read_imagef(srcUV, sampler, srcCoord);
        write_imagef(dstUV, (int2)(x, y), pixel);
    }
}
