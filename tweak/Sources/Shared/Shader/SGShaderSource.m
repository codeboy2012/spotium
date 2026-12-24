#import "Shared/Shader/SGShaderSource.h"

NSString *SGShaderVertexFunctionName(void) { return @"sg_vertex"; }

NSString *SGShaderFragmentFunctionName(SGShaderTemplate kind) {
    switch (kind) {
        case SGShaderTemplatePrism: return @"sg_prism";
        case SGShaderTemplateCaustics: return @"sg_caustics";
        case SGShaderTemplatePulse: return @"sg_pulse";
        case SGShaderTemplateAurora: return @"sg_aurora";
        case SGShaderTemplateLiquid: return @"sg_liquid";
        default: return @"sg_prism";
    }
}

// The uniform block is 8 float4 values (128 bytes), matching SGShaderUniforms in the renderer.
// p0: time (s), view aspect (w/h), unused, unused
// p1: audio level, bass, treble, beat envelope
// p2: lyric line progress, word progress, line-change energy, lyrics available (0/1)
// c0: palette[0].rgb, artwork mix        c1: palette[1].rgb, speed
// c2: palette[2].rgb, intensity          c3: palette[3].rgb, audioReactive (0/1)
// c4: lyricsReactive (0/1), artwork available (0/1), unused, unused
NSString *SGShaderMetalSource(void) {
    static NSString *source;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        source = @R"METAL(
#include <metal_stdlib>
using namespace metal;

struct SGUniforms {
    float4 p0;
    float4 p1;
    float4 p2;
    float4 c0;
    float4 c1;
    float4 c2;
    float4 c3;
    float4 c4;
};

struct SGOut {
    float4 pos [[position]];
    float2 uv;
};

vertex SGOut sg_vertex(uint vid [[vertex_id]]) {
    float2 p = float2(float((vid << 1) & 2u), float(vid & 2u));
    SGOut o;
    o.pos = float4(p * float2(2.0, -2.0) + float2(-1.0, 1.0), 0.0, 1.0);
    o.uv = p;
    return o;
}

inline float sg_hash(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

inline float sg_noise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = sg_hash(i);
    float b = sg_hash(i + float2(1.0, 0.0));
    float c = sg_hash(i + float2(0.0, 1.0));
    float d = sg_hash(i + float2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

inline float sg_fbm(float2 p) {
    float value = 0.0;
    float amp = 0.5;
    for (int i = 0; i < 3; i++) {
        value += amp * sg_noise(p);
        p = p * 2.03 + float2(17.1, 9.2);
        amp *= 0.5;
    }
    return value;
}

inline float3 sg_palette(float t, float3 a, float3 b, float3 c, float3 d) {
    t = fract(t) * 4.0;
    float i = floor(t);
    float f = fract(t);
    f = f * f * (3.0 - 2.0 * f);
    if (i < 1.0) return mix(a, b, f);
    if (i < 2.0) return mix(b, c, f);
    if (i < 3.0) return mix(c, d, f);
    return mix(d, a, f);
}

inline float2 sg_coverUV(float2 uv, float aspect) {
    float2 tex = uv;
    if (aspect > 1.0) tex.y = 0.5 + (uv.y - 0.5) / aspect;
    else tex.x = 0.5 + (uv.x - 0.5) * aspect;
    return tex;
}

inline float3 sg_art(float2 uv, texture2d<float> artwork, sampler smp, float available, float aspect) {
    if (available < 0.5) return float3(0.08, 0.09, 0.12);
    return artwork.sample(smp, sg_coverUV(uv, aspect)).rgb;
}

inline float3 sg_vignette(float3 col, float2 uv) {
    float2 q = uv - 0.5;
    float v = 1.0 - smoothstep(0.25, 0.82, dot(q, q) * 1.9);
    // Soft shoulder keeps bright caustics and rings from clipping to flat white, and the slight
    // global dim leaves room for the player's white labels over any shader.
    col *= 0.86;
    col = col / (1.0 + col * 0.16);
    return col * mix(0.55, 1.0, v);
}

// ---------------------------------------------------------------- Prism
fragment float4 sg_prism(SGOut in [[stage_in]],
                         constant SGUniforms &u [[buffer(0)]],
                         texture2d<float> artwork [[texture(0)]],
                         sampler smp [[sampler(0)]]) {
    float aspect = max(u.p0.y, 0.05);
    float t = u.p0.x * u.c1.w;
    float speed = max(u.c1.w, 0.1);
    float intensity = u.c2.w;
    float mixAmt = u.c0.w;
    float audioOn = u.c3.w;
    float lyricsOn = u.c4.x;
    float aLevel = u.p1.x * audioOn;
    float aBass = u.p1.y * audioOn;
    float aTreble = u.p1.z * audioOn;
    float aBeat = u.p1.w * audioOn;

    float3 p0 = u.c0.rgb, p1 = u.c1.rgb, p2 = u.c2.rgb, p3 = u.c3.rgb;
    float2 p = (in.uv - 0.5) * float2(aspect, 1.0);
    // Broad, slowly moving refraction field. Bass and treble bend different directions.
    float warp = sin(p.y * 3.1 + t * 0.55 + sin(p.x * 2.2 + t * 0.31) * 1.3);
    float bands = sin((p.x * 2.6 + p.y * warp * 0.9 + t * 0.62) * 2.2)
                + sin((p.y * 3.4 - p.x * 1.7 - t * 0.41) * 1.7 + warp * 0.8);
    float band = 0.5 + 0.25 * bands;
    band += (aBass - aTreble) * 0.18;

    float3 spectral = sg_palette(band * 0.92 + t * 0.035 + 0.08 * sin(t * 0.4), p0, p1, p2, p3);
    float ridge = pow(saturate(0.5 + 0.5 * sin(band * 6.283 + t * 0.8)), 4.0);

    // Chromatic split artwork: three slightly displaced samples make the cover feel refracted.
    float2 off = float2(0.010, 0.006) * (0.6 + 0.5 * sin(t * 0.7)) * (1.0 + aTreble * 0.8);
    float3 artR = sg_art(in.uv + off, artwork, smp, u.c4.y, aspect);
    float3 artG = sg_art(in.uv, artwork, smp, u.c4.y, aspect);
    float3 artB = sg_art(in.uv - off, artwork, smp, u.c4.y, aspect);
    float3 art = float3(artR.r, artG.g, artB.b);
    float luma = dot(artG, float3(0.299, 0.587, 0.114));
    // The cover colours the refraction without letting its own shapes replace the bands: it
    // reads as a soft tinted texture and a chromatic fringe, strongest when Artwork mix is high.
    float3 artTint = art * (0.34 + 0.62 * spectral) + spectral * (0.16 + 0.26 * luma);

    float3 col = mix(spectral * (0.62 + 0.35 * intensity), artTint, saturate(mixAmt * 0.52));
    col += spectral * ridge * (0.26 + 0.20 * intensity) * (1.0 + aLevel * 0.7 + aBeat * 0.9);
    col += p3 * pow(saturate(aBeat), 2.0) * 0.22;
    col += art * (0.04 + 0.07 * mixAmt) * luma;

    // Lyric progress sweeps a soft bright seam across the bands; word progress sharpens it.
    float seamX = u.p2.x;
    float seam = exp(-pow((in.uv.x - seamX) * 3.4, 2.0));
    float lyricPulse = u.p2.z * u.p2.w * lyricsOn;
    col += (p3 * 0.55 + spectral * 0.35) * seam * (0.22 * lyricsOn + 0.65 * lyricPulse);
    col += p2 * pow(saturate(u.p2.y), 5.0) * 0.12 * lyricsOn;

    // Gentle top/bottom shade keeps the player controls readable.
    col *= 0.72 + 0.28 * smoothstep(0.0, 0.35, in.uv.y) * (1.0 - smoothstep(0.65, 1.0, in.uv.y));
    return float4(sg_vignette(saturate(col), in.uv), 1.0);
}

// ---------------------------------------------------------------- Caustics
fragment float4 sg_caustics(SGOut in [[stage_in]],
                            constant SGUniforms &u [[buffer(0)]],
                            texture2d<float> artwork [[texture(0)]],
                            sampler smp [[sampler(0)]]) {
    float aspect = max(u.p0.y, 0.05);
    float t = u.p0.x * u.c1.w;
    float intensity = u.c2.w;
    float mixAmt = u.c0.w;
    float audioOn = u.c3.w;
    float lyricsOn = u.c4.x;
    float aLevel = u.p1.x * audioOn;
    float aBass = u.p1.y * audioOn;
    float aTreble = u.p1.z * audioOn;
    float aBeat = u.p1.w * audioOn;

    float3 p0 = u.c0.rgb, p1 = u.c1.rgb, p2 = u.c2.rgb, p3 = u.c3.rgb;
    float2 p = (in.uv - 0.5) * float2(aspect, 1.0);
    float2 flow = p * 4.2 + float2(t * 0.20, -t * 0.14);
    // Two warped wave layers interfere like sunlight through moving water.
    float2 q = flow;
    q += float2(sin(q.y * 1.7 + t * 0.45), cos(q.x * 1.5 - t * 0.36)) * 0.55;
    q += float2(sin(q.y * 2.9 - t * 0.22), cos(q.x * 2.4 + t * 0.27)) * 0.26;
    float wave = sin(q.x * 2.1 + q.y * 1.3 + t * 0.3) * cos(q.y * 2.4 - q.x * 0.9 - t * 0.21);
    float caustic = pow(saturate(1.0 - abs(wave)), 5.0);
    float glint = pow(saturate(sg_fbm(q * 1.8 + t * 0.15)), 3.0);

    // Underwater lens: distort the cover slightly, more with treble and intensity.
    float2 distort = float2(sin(q.y * 2.0 + t * 0.4), cos(q.x * 2.2 - t * 0.3)) * (0.008 + 0.012 * aTreble + 0.006 * aBass) * intensity;
    float3 art = sg_art(in.uv + distort, artwork, smp, u.c4.y, aspect);
    float3 water = mix(p2 * 0.70, p0, saturate(0.35 + 0.5 * (p.y + 0.5) + 0.12 * sin(t * 0.3)));
    water = mix(water, p1, saturate(caustic * 0.9 + glint * 0.35));
    float3 col = mix(water * (0.75 + 0.3 * intensity), art * float3(0.78, 1.02, 1.08) + p1 * 0.14, saturate(mixAmt * 0.80));
    col += p3 * caustic * (0.34 + 0.30 * intensity) * (1.0 + aLevel * 0.55 + aTreble * 0.5);
    col += p1 * glint * (0.12 + 0.15 * intensity);
    col += p3 * aBeat * 0.25 * (0.35 + caustic);

    // Lyrics: a broadening warm ripple crosses the water with the current line and word.
    float rippleX = u.p2.x;
    float ripple = exp(-pow((in.uv.x - rippleX) * 2.8, 2.0)) * (0.35 + 0.55 * sin(q.y * 3.0 + t * 0.7));
    float lyricPulse = u.p2.z * u.p2.w * lyricsOn;
    col += (p3 * 0.65 + p1 * 0.25) * saturate(ripple) * (0.18 * lyricsOn + 0.42 * lyricPulse);
    col += p3 * u.p2.y * 0.10 * lyricsOn;

    col *= 0.78 + 0.22 * smoothstep(0.0, 0.30, in.uv.y) * (1.0 - smoothstep(0.70, 1.0, in.uv.y));
    return float4(sg_vignette(saturate(col), in.uv), 1.0);
}

// ---------------------------------------------------------------- Pulse
fragment float4 sg_pulse(SGOut in [[stage_in]],
                         constant SGUniforms &u [[buffer(0)]],
                         texture2d<float> artwork [[texture(0)]],
                         sampler smp [[sampler(0)]]) {
    float aspect = max(u.p0.y, 0.05);
    float t = u.p0.x * u.c1.w;
    float intensity = u.c2.w;
    float mixAmt = u.c0.w;
    float audioOn = u.c3.w;
    float lyricsOn = u.c4.x;
    float aLevel = u.p1.x * audioOn;
    float aBass = u.p1.y * audioOn;
    float aTreble = u.p1.z * audioOn;
    float aBeat = u.p1.w * audioOn;

    float3 p0 = u.c0.rgb, p1 = u.c1.rgb, p2 = u.c2.rgb, p3 = u.c3.rgb;
    float2 p = (in.uv - 0.5) * float2(aspect, 1.0);
    float r = length(p);
    float angle = atan2(p.y, p.x);
    float zoom = 1.0 + 0.055 * aBeat + 0.02 * sin(t * 0.8) + 0.025 * aBass;
    float3 art = sg_art((in.uv - 0.5) / zoom + 0.5, artwork, smp, u.c4.y, aspect);
    float luma = dot(art, float3(0.299, 0.587, 0.114));

    // Concentric rings travelling outward; baseline breathing stays gentle without audio.
    float ph = r * 17.0 - t * 3.2 - aBass * 3.0;
    float rings = pow(saturate(0.5 + 0.5 * sin(ph)), 7.0);
    float rings2 = pow(saturate(0.5 + 0.5 * sin(ph * 0.47 + 1.7)), 5.0);
    float core = exp(-r * r * 8.0);
    float3 base = mix(p0 * 0.45, p2 * 0.55, saturate(r * 1.25));
    base += p1 * (rings * 0.55 + rings2 * 0.18) * (0.35 + 0.65 * intensity);
    float3 col = mix(base, art * (0.78 + 0.35 * rings) + p2 * 0.12, saturate(mixAmt * 0.72));
    col += p3 * rings * (0.16 + 0.30 * aBeat + 0.20 * aBass + 0.12 * aLevel) * intensity * (0.72 + 0.55 * luma);
    col += p3 * core * (0.16 + 0.36 * aBeat + 0.10 * sin(t * 1.3)) * intensity;
    col += p1 * rings2 * aTreble * 0.22;

    // Angular lyric sweep: the current word advances a spoke; line changes pulse the core.
    float sweep = exp(-pow(sin((angle - u.p2.y * 6.283 + t * 0.15) * 0.5) * 3.2, 2.0));
    float lyricPulse = u.p2.z * u.p2.w * lyricsOn;
    col += p1 * sweep * (0.12 * lyricsOn + 0.20 * lyricPulse) * smoothstep(0.05, 0.55, r);
    col += p3 * u.p2.x * 0.10 * lyricsOn * (0.4 + 0.6 * rings);
    col *= 0.80 + 0.20 * smoothstep(0.0, 0.35, in.uv.y) * (1.0 - smoothstep(0.65, 1.0, in.uv.y));
    return float4(sg_vignette(saturate(col), in.uv), 1.0);
}

// ---------------------------------------------------------------- Aurora
fragment float4 sg_aurora(SGOut in [[stage_in]],
                          constant SGUniforms &u [[buffer(0)]],
                          texture2d<float> artwork [[texture(0)]],
                          sampler smp [[sampler(0)]]) {
    float aspect = max(u.p0.y, 0.05);
    float t = u.p0.x * u.c1.w;
    float intensity = u.c2.w;
    float mixAmt = u.c0.w;
    float audioOn = u.c3.w;
    float lyricsOn = u.c4.x;
    float aLevel = u.p1.x * audioOn;
    float aBeat = u.p1.w * audioOn;

    float3 p0 = u.c0.rgb, p1 = u.c1.rgb, p2 = u.c2.rgb, p3 = u.c3.rgb;
    float2 p = (in.uv - 0.5) * float2(aspect, 1.0);
    float3 night = mix(float3(0.015, 0.024, 0.055), p0 * 0.16, 0.45 + 0.25 * p.y);
    float3 col = night;

    // Four soft curtains drift at different speeds and phases.
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float speed = 0.55 + fi * 0.13;
        float y0 = -0.30 + fi * 0.15 + sin(p.x * (1.3 + fi * 0.17) + t * 0.24 * speed + fi * 1.9) * 0.13
                 + sin(p.x * 3.4 - t * 0.15 * speed + fi * 0.7) * 0.035;
        float width = 0.055 + fi * 0.016 + 0.02 * aLevel;
        float d = (p.y - y0) / width;
        float curtain = exp(-d * d);
        float rays = 0.62 + 0.38 * sin(p.x * (10.0 + fi * 2.0) + t * 0.7 * speed + fi);
        float3 tint = i == 0 ? p0 : (i == 1 ? p1 : (i == 2 ? p2 : p3));
        col += tint * curtain * rays * (0.28 + 0.24 * intensity) * (0.75 + 0.25 * sin(t * 0.3 + fi * 2.1));
        // Lower glow skirt.
        float skirt = exp(-max(p.y - y0, 0.0) * 7.5) * smoothstep(y0 - 0.02, y0 + 0.15, p.y);
        col += tint * skirt * rays * 0.10 * intensity;
    }

    // A sparse star field adds depth and a subtle treble sparkle.
    float star = pow(sg_hash(floor(in.uv * float2(aspect, 1.0) * 190.0)), 32.0);
    col += p3 * star * (0.25 + 0.5 * aLevel);

    float3 art = sg_art(in.uv, artwork, smp, u.c4.y, aspect);
    float horizon = smoothstep(0.45, 1.0, in.uv.y);
    col = mix(col, col * 0.72 + art * 0.55, saturate(mixAmt * 0.62 * horizon));
    col += art * 0.07 * mixAmt;

    // Lyrics drive a slow curtain of light: its x position follows the line, its sharpness the word.
    float sweepX = u.p2.x;
    float lineBand = exp(-pow((in.uv.x - sweepX) * 2.4, 2.0)) * (0.35 + 0.65 * exp(-pow((p.y + 0.04) * 2.6, 2.0)));
    float lyricPulse = u.p2.z * u.p2.w * lyricsOn;
    col += (p3 * 0.75 + p1 * 0.35) * lineBand * (0.16 * lyricsOn + 0.72 * lyricPulse);
    col += p2 * pow(saturate(u.p2.y), 4.0) * 0.18 * lyricsOn;
    col += p3 * aBeat * 0.10;

    col *= 0.80 + 0.20 * smoothstep(0.0, 0.30, in.uv.y) * (1.0 - smoothstep(0.72, 1.0, in.uv.y));
    return float4(sg_vignette(saturate(col), in.uv), 1.0);
}

// ---------------------------------------------------------------- Liquid
fragment float4 sg_liquid(SGOut in [[stage_in]],
                          constant SGUniforms &u [[buffer(0)]],
                          texture2d<float> artwork [[texture(0)]],
                          sampler smp [[sampler(0)]]) {
    float aspect = max(u.p0.y, 0.05);
    float t = u.p0.x * u.c1.w;
    float intensity = u.c2.w;
    float mixAmt = u.c0.w;
    float audioOn = u.c3.w;
    float lyricsOn = u.c4.x;
    float aLevel = u.p1.x * audioOn;
    float aBass = u.p1.y * audioOn;
    float aBeat = u.p1.w * audioOn;

    float3 p0 = u.c0.rgb, p1 = u.c1.rgb, p2 = u.c2.rgb, p3 = u.c3.rgb;
    float2 p = (in.uv - 0.5) * float2(aspect, 1.0);
    // Slow swirl before the blob field, like liquid seen through curved glass.
    float swirl = 0.35 * sin(t * 0.25 + p.y * 2.0) + 0.15 * aBass;
    float cs = cos(swirl), sn = sin(swirl);
    float2 q = float2(p.x * cs - p.y * sn, p.x * sn + p.y * cs);

    // Metallic metaballs: smooth reciprocal-distance field gives soft unions and bright rims.
    float field = 0.0;
    float hot = 0.0;
    for (int i = 0; i < 5; i++) {
        float fi = float(i);
        float2 center = float2(
            sin(t * (0.21 + fi * 0.037) + fi * 1.7) * (0.34 - fi * 0.025),
            cos(t * (0.17 + fi * 0.041) + fi * 2.3) * (0.40 - fi * 0.03)
        );
        float radius = (0.13 + fi * 0.022) * (1.0 + 0.18 * intensity + 0.30 * aBass + 0.55 * aBeat);
        float2 d = q - center;
        field += (radius * radius) / (dot(d, d) + 0.012);
        hot += exp(-dot(d, d) * 22.0) * (0.25 + 0.75 * (i == 1 || i == 3 ? 1.0 : 0.45));
    }
    float body = smoothstep(0.55, 1.25, field);
    float rim = pow(saturate(body * (1.0 - body) * 4.0), 1.4);

    float3 deep = mix(p0 * 0.42, float3(0.025, 0.045, 0.07), 0.35);
    float3 lava = sg_palette(t * 0.05 + field * 0.42 + 0.1 * aBeat, p0, p2, p1, p3);
    float3 col = mix(deep, lava * (0.55 + 0.5 * body), body * 0.92);
    col += p3 * rim * (0.24 + 0.26 * intensity) * (0.7 + 0.5 * aBeat);
    col += p3 * hot * (0.08 + 0.16 * aLevel);

    // Artwork melts into the blob interior with a slight lens pull toward each blob.
    float2 artUV = in.uv + (q * 0.035) * body;
    float3 art = sg_art(artUV, artwork, smp, u.c4.y, aspect);
    col = mix(col, art * (0.88 + 0.35 * body) + lava * 0.10 * body, saturate(mixAmt * 0.62) * (0.35 + 0.65 * body));

    // Lyric progress flows as a bright warm vein across the liquid; line changes flare the rim.
    float vein = exp(-pow((in.uv.x - u.p2.x) * 3.0 - sin(p.y * 5.0 + t * 0.8) * 0.35, 2.0));
    float lyricPulse = u.p2.z * u.p2.w * lyricsOn;
    col += (p3 * 0.55 + p2 * 0.30) * vein * (0.12 * lyricsOn + 0.48 * lyricPulse);
    col += p1 * pow(saturate(u.p2.y), 4.0) * 0.12 * lyricsOn * body;
    col *= 0.82 + 0.18 * smoothstep(0.0, 0.32, in.uv.y) * (1.0 - smoothstep(0.68, 1.0, in.uv.y));
    return float4(sg_vignette(saturate(col), in.uv), 1.0);
}
)METAL";
    });
    return source;
}
