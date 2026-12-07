shader_type canvas_item;
render_mode unshaded;

// TRUE 1-MATERIAL PRODUCTION OCCLUSION SHADER (ZERO per-tree material clones, ZERO batch breaks!)
// Anchor every tree & cottage Sprite2D at its ground base (offset.y = -height/2):
// MODEL_MATRIX[3].y automatically gives each tree's exact ground base_y in the vertex shader!
// Supports up to 8 simultaneous actors (Hero + Fox Companion + Patrols) in ONE shared ShaderMaterial.
uniform int mode = 1; // 0=Alpha Fade, 1=Bayer Cutout, 2=Solid (for Silhouette+Outline), 3=Bayer Fade (37.5% keep)
uniform int actor_count = 1;
// xy = actor center in native 480x270 pixels, z = clear radius px, w = eased visibility amount [0..1]
uniform vec4 actors[8];
// actor feet Y in native 480x270 pixels (for exact per-actor behind-depth test!)
uniform float actor_feet_y[8];
uniform float soft_ring_px = 13.0;
uniform float pixel_scale = 4.0;
uniform float fade_opacity = 0.40;
// Optional manual override (>0 for TileMapLayer where origin is map corner; 0 = auto from MODEL_MATRIX[3].y!)
uniform float override_base_y = 0.0;

varying vec2 v_world_px;
varying float v_base_y_px;

float bayer4(vec2 cell) {
    int x = int(mod(floor(cell.x), 4.0));
    int y = int(mod(floor(cell.y), 4.0));
    int idx = y * 4 + x;
    int m[16] = int[](
         0,  8,  2, 10,
        12,  4, 14,  6,
         3, 11,  1,  9,
        15,  7, 13,  5
    );
    return (float(m[idx]) + 0.5) / 16.0;
}

void vertex() {
    vec2 screen_px = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
    v_world_px = screen_px / max(1.0, pixel_scale);
    v_base_y_px = (override_base_y > 0.5) ? override_base_y : (MODEL_MATRIX[3].y / max(1.0, pixel_scale));
}

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    if (tex.a < 0.5) {
        discard;
    }

    vec2 cell = floor(v_world_px);

    if (mode == 2) {
        COLOR = tex;
    } else if (mode == 0) {
        // Whole-object alpha fade (washes out colors and breaks pixel art crispness!)
        float max_amt = 0.0;
        for (int i = 0; i < 8; i++) {
            if (i >= actor_count) break;
            if (actor_feet_y[i] < v_base_y_px) {
                // Only fade the tree near this actor's X span (within 95px of actor)
                float dx = abs(v_world_px.x - actors[i].x);
                if (dx < 82.0) {
                    max_amt = max(max_amt, actors[i].w);
                }
            }
        }
        COLOR = vec4(tex.rgb, mix(1.0, fade_opacity, max_amt));
    } else {
        // Pure crisp 4x4 Bayer cutout (mode=1: keep=0) or Bayer dithered fade (mode=3: keep=6/16=0.375)
        float keep = (mode == 3) ? 0.375 : 0.0;
        float min_solid = 1.0;

        for (int i = 0; i < 8; i++) {
            if (i >= actor_count) break;
            float amt = actors[i].w;
            if (amt <= 0.001) continue;
            if (actor_feet_y[i] >= v_base_y_px) continue;

            float radius = actors[i].z;
            float d = distance(cell + 0.5, actors[i].xy);
            float reach = (radius + soft_ring_px) * amt;
            float solid = clamp((d - (reach - soft_ring_px)) / max(1.0, soft_ring_px), 0.0, 1.0);
            solid = max(solid, keep);
            min_solid = min(min_solid, solid);
        }

        if (min_solid <= bayer4(cell)) {
            discard;
        }
        COLOR = tex;
    }
}
