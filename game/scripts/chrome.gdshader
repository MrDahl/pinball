shader_type spatial;
render_mode unshaded;
uniform sampler2D cap : source_color, filter_linear_mipmap, repeat_disable;
void fragment(){
	vec3 v=normalize(VIEW); vec3 x=normalize(vec3(v.z,0.0,-v.x)); vec3 y=cross(v,x);
	vec2 uv=vec2(dot(x,NORMAL),-dot(y,NORMAL))*0.495+0.5;
	ALBEDO=texture(cap,uv).rgb;
}
