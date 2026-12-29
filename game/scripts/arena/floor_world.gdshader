shader_type spatial;
// Blockforge: day and night artwork plus light that belongs to the rules (mine, core, lanterns).
uniform sampler2D a : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D b : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D mask : filter_linear_mipmap;
uniform float night = 0.0;
uniform float mine = 0.0;
uniform float energy = 0.0;
uniform float clock = 0.0;
uniform vec2 core;
uniform vec3 lan0; uniform vec3 lan1; uniform vec3 lan2;
float pool(vec2 p, vec3 l){ float d = distance(p,l.xy); return l.z*exp(-d*d*0.075); }
void fragment(){
	vec2 p = vec2(UV.x*10.0-5.0, UV.y*21.0); vec2 m = texture(mask,UV).rg;
	float lit = min(1.0,pool(p,lan0)+pool(p,lan1)+pool(p,lan2));
	vec3 day = texture(a,UV).rgb; vec3 c = mix(day, texture(b,UV).rgb, night);
	c += day*vec3(1.0,0.66,0.32)*lit*night*0.95;
	c = mix(c, c*vec3(0.42,0.36,0.62), energy);
	float d = distance(p,core); float wave = pow(0.5+0.5*sin(d*2.2-clock*7.0),6.0)*exp(-d*0.16);
	ALBEDO = c; ROUGHNESS = 0.6; SPECULAR = 0.2;
	EMISSION = day*vec3(1.0,0.62,0.28)*lit*night*0.42 + day*m.r*(mine*(0.45+0.35*sin(clock*5.0-p.y*1.6))+night*0.22) + vec3(0.75,0.25,1.0)*(m.g*(0.12*night+energy*(0.5+0.5*sin(clock*8.0-d*1.8))) + energy*wave*0.28);
}
