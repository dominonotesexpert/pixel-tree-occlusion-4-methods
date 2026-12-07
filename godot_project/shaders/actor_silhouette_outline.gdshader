shader_type canvas_item;
render_mode unshaded;

// Crisp Silhouette + 1px Bright Edge Outline Overlay (drawn ONLY where character is occluded behind canopy/roof!)
uniform vec4 fill_color : source_color = vec4(0.11, 0.14, 0.26, 0.88);
uniform vec4 outline_color : source_color = vec4(0.98, 0.96, 0.78, 1.0);
uniform float amount : hint_range(0.0, 1.0) = 1.0;

void fragment() {
    if (amount <= 0.01) {
        discard;
    }
    vec2 px = TEXTURE_PIXEL_SIZE;
    float a = texture(TEXTURE, UV).a;
    if (a < 0.5) {
        discard;
    }
    float a_l = texture(TEXTURE, UV + vec2(-px.x, 0.0)).a;
    float a_r = texture(TEXTURE, UV + vec2( px.x, 0.0)).a;
    float a_u = texture(TEXTURE, UV + vec2(0.0, -px.y)).a;
    float a_d = texture(TEXTURE, UV + vec2(0.0,  px.y)).a;
    float around = min(min(a_l, a_r), min(a_u, a_d));
    if (around < 0.5) {
        COLOR = vec4(outline_color.rgb, outline_color.a * amount);
    } else {
        COLOR = vec4(fill_color.rgb, fill_color.a * amount);
    }
}
