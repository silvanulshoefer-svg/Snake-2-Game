shader_type canvas_item;
render_mode unshaded;

// The material is on the floor quad. No screen copy, camera displacement or engine TIME.
uniform float age = 0.0;
uniform float strength : hint_range(0,1) = 1.0;
uniform int event_style = 0;
// UV origin, age since a bite or graze, and strength. The board clock freezes on pause.
uniform vec4 impact = vec4(0.5, 0.5, 2., 0.);
uniform float tempo = 1.0;
uniform float change_age = 0.0;
const float TAU_F = 6.2831853;

float line(float distance_to_line, float width) {
	return 1.0 - smoothstep(width, width + 0.012, abs(distance_to_line));
}
vec3 spectrum(float hue) {
	return 0.54 + 0.46 * cos(TAU_F * (hue + vec3(0.02,0.34,0.66)));
}
vec4 psyche(vec2 uv, float t) {
	vec2 p = (uv - 0.5) * vec2(2.,1.);
	p += 0.027 * vec2(sin(6.*p.y+t*.67),cos(5.*p.x-t*.41));
	vec2 offset = (uv - impact.xy) * vec2(2.,1.);
	float dist = length(offset);
	float ripple = (1.-smoothstep(.014,.075,abs(dist-impact.z*.68))) * impact.w * max(0.,1.-impact.z);
	p += offset / max(.04,dist) * ripple * .042;
	float glitch = smoothstep(.93,.995,sin(t*.81)) * smoothstep(.4,.8,abs(p.x));
	p.x += sin(floor(uv.y*18.)*8.2+t*.4) * glitch * .018;
	p -= vec2(.12*sin(t*.23),.09*cos(t*.31));
	float r = length(p);
	float a = atan(p.y,p.x + 0.00001);
	float crest = pow(0.5+0.5*sin(t*.56-1.3), 4.);
	float fold = cos(6.*a + 5.*r + t*.32);
	float other = cos(9.*a - 6.*r - t*.24);
	float petals = mix(fold,other,.48+.43*sin(t*.19));
	float wave = 11.*r - t*.64 + petals*(1.1 + crest*.45);
	float band = abs(fract(wave*.50)-.5)*2.;
	float etched = 1.-smoothstep(.03,.14,band);
	float foil = 1.-smoothstep(.035,.14,abs(band-.18));
	float hue = .17*t*.22 + .65*r + petals*.11 + .15*sin(wave);
	vec3 pigment = spectrum(hue);
	vec3 col = mix(vec3(.04,.055,.16), pigment*.63, .23+.29*cos(wave)*cos(wave));
	col += etched*mix(pigment,vec3(.98,.88,1.),.4) + foil*.42*spectrum(hue+.25);
	// Each folded sector carries a drifting bead and its chromatic echo.
	float bead = line(sin(3.*a + r*2.+t*.16),.04)*line(sin(13.*r-t*.8),.07);
	col += bead*.7*vec3(.9,.83,1.);
	// Inner guilloche and outer stained-glass facets trade prominence across a cycle.
	float glass = smoothstep(-.58,.72,cos(wave*2.2 + fold*2.1));
	col += glass * spectrum(hue-.16) * (.19+.19*crest);
	float lace = line(sin(r*24.-1.5*t + cos(a*12. + .44*t)*1.65),.025);
	col += lace * spectrum(hue+.17) * (.29+.40*crest);
	vec2 motes=p*vec2(14.,14.)+vec2(t*.14,-t*.12);
	vec2 d=fract(motes)-.5;
	float pin = 1.-smoothstep(.018,.07,abs(d.x)+abs(d.y)*.66);
	col += pin*(.5+.5*cos(dot(floor(motes),vec2(4.7,7.1))+t))*vec3(.82,.91,1.);
	float iris = line(sin(18.*r - t*.75 + 2.*cos(8.*a-t*.38)), .045);
	col += spectrum(hue+.38) * (iris*(.11+.25*crest) + ripple*.65);
	return vec4(col, .31 + .22*etched + .08*crest);
}
float hash21(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7))) * 43758.5453);
}
vec4 weather(vec2 uv,float t){
	vec2 p=(uv-.5)*vec2(2.,1.);
	float edges=smoothstep(.19,.95,length(p));
	if(event_style==1){
		float snow=0.;
		for(int i=0;i<2;i++){
			float layer=float(i);
			vec2 q=uv*vec2(36.,18.)/(1.+layer*.5);
			q-=vec2(t*(1.4+layer)+sin(t*.8)*.7,t*(.5+layer*.4));
			vec2 cell=floor(q);
			vec2 d=fract(q)-vec2(.25+.5*hash21(cell),.25+.5*hash21(cell+7.));
			float flake=length(d*vec2(.8,1.5));
			snow+= (1.-smoothstep(.02,.10,flake))*(.5+.5*hash21(cell+1.));
		}
		float gust=pow(.5+.5*sin(uv.y*22.+sin(uv.x*5.+t)+t*1.3),12.);
		float rim = min(min(uv.y,1.-uv.y),2.*min(uv.x,1.-uv.x));
		float frost = (1.-smoothstep(.0,.048,rim)) * pow(.5+.5*cos(70.*p.x+58.*p.y+sin(t*.4)),3.);
		return vec4(.62,.88,1.,.04+snow*.6+gust*.14*edges+frost*.30);
	}
	if(event_style==2){
		float drift=t*(tempo>1.?-2.:1.);
		float streak=pow(.5+.5*cos(uv.y*117.+uv.x*6.),22.);
		float dash=smoothstep(.36,.9,sin(uv.x*19.+drift*5.+floor(uv.y*19.)));
		return vec4(tempo>1.?vec3(1.,.63,.21):vec3(.41,.83,1.), edges*(streak*dash*.18 + line(abs(p.x)-change_age*1.8-.06,.012)*.3*exp(-change_age*3.)));
	}
	if(event_style==3){
		float strip=pow(.5+.5*cos(uv.y*157.+sin(t)*4.),16.);
		float split=sin(uv.y*23.+t)*.035;
		float mirror=1.-smoothstep(.02,.09,abs(fract((abs(p.x+split)+abs(fract(uv.y*4.)-.5)*.17-t*.16)*6.)-.5));
		return vec4(.69,.49,.97,edges*(strip*.10+mirror*.25)*(.55+.45*exp(-t*1.6)));
	}
	float heat=pow(.5+.5*sin(p.y*31.+sin(p.x*19.+t)*1.2-t*2.),9.);
	vec2 ash = p*vec2(34.,23.) + vec2(sin(t*.8)*.4,t*.75);
	float ember = 1.-smoothstep(.02,.095,length(fract(ash)-.5));
	return vec4(1.,.37+.25*ember,.12,edges*(heat*.11+ember*.42));
}
void fragment() {
	vec4 ink = event_style==0 ? psyche(UV,age) : weather(UV,age);
	COLOR=vec4(ink.rgb,ink.a*strength);
}
