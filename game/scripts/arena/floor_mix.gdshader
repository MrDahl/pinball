shader_type spatial;
uniform sampler2D a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D b : source_color, filter_linear_mipmap_anisotropic;
uniform float k = 0.0;
void fragment(){ ALBEDO = mix(texture(a,UV).rgb, texture(b,UV).rgb, k); ROUGHNESS = 0.55; SPECULAR = 0.25; }
