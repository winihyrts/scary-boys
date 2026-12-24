shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform bool wall = false;
uniform int estilo = 0; // 0 pedra, 1 praia (cap. 7), 2 floresta (cap. 8) — o world.gd escolhe pelo "tema" do capítulo
uniform vec3 tint : source_color = vec3(1.0); // tom do capítulo (Claude: cada fase muda a cor das pedras)
varying vec3 p;
varying vec3 n;
float hash(vec2 a) {
	vec3 v = fract(a.xyx * vec3(.1031,.103,.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}
void vertex(){
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	n = mat3(MODEL_MATRIX)*NORMAL;
}

// Ilha da Fome • a paleta do capítulo seleciona o acabamento.
float ilha_noise(vec2 uv){
 vec2 g=floor(uv), f=fract(uv);
 f=f*f*(3.0-2.0*f);
 return mix(mix(hash(g),hash(g+vec2(1.,0.)),f.x),mix(hash(g+vec2(0.,1.)),hash(g+1.),f.x),f.y);
}
vec3 ilha(vec2 uv, bool sand, bool top){
 vec2 q=(floor(uv*22.)+.5)/22.;
 float coarse=ilha_noise(q*.68);
 float med=ilha_noise(q*2.3);
 float fleck=hash(floor(q*7.3));
 float grain=hash(floor(q*22.));
 vec3 col;
 if(wall){
  vec2 g=(q+vec2(1.,0.))/(top ? vec2(1.,1.) : vec2(1.12,.52));
  g.x+=.5*mod(floor(g.y),2.);
  vec2 local=fract(g);
  vec2 d=min(local,1.-local);
  float seed=hash(floor(g));
  float dist=min(min(d.x,d.y),(d.x+d.y-.091)*.72)-.042*step(.83,fleck);
  float edge=step(.038,dist);
  float lip=step(dist,.096)*step(.98,local.x+local.y)*edge;
  if(sand){
   float stripe=floor(q.y*11.+med*2.)*.56;
   col=mix(vec3(.439,.211,.143),vec3(.77,.478,.263),.31+.44*seed+.16*sin(stripe));
   col=mix(col,vec3(.932,.663,.359),.46*step(.74,med+.1*fleck));
   if(top){col=mix(col,vec3(.89,.572,.309),.43);}
   else {col*=.63+.37*smoothstep(.0,1.35,p.y);}
  }else{
   col=mix(vec3(.117,.121,.188),vec3(.299,.319,.38),seed);
   float moss=med*.41+coarse*.37+fleck*.19+.16*float(top);
   col=mix(col,vec3(.23,.488,.191),step(.56,moss)*.94);
   col=mix(col,vec3(.423,.65,.248),step(.73,moss)*.73);
   if(!top){
    float root=abs(fract(q.x*.87+.085*sin(q.y*4.)+med*.11)-.5);
    col=mix(col,vec3(.176,.113,.132),step(root,.062)*step(.38,p.y));
    col*=.55+.45*smoothstep(.1,1.85,p.y);
   }
  }
  col*=.37+.63*edge+.23*lip;
  col*=.84+.13*grain+.09*fleck;
 }else if(sand){
  float dunes=q.y*9.2+2.3*sin(q.x*1.9+coarse*2.1)+med*.64;
  col=mix(vec3(.544,.321,.203),vec3(.906,.686,.396),coarse*.8+med*.2);
  col*=.94+.065*step(.65,sin(dunes))-.05*step(.73,sin(dunes+.75));
  col*=.925+.09*grain+.056*fleck;
  if(grain>.97){col*=fleck<.5 ? .69 : 1.28;}
  vec2 f=fract(q*.57)-.5;
  float seed=hash(floor(q*.57));
  if(seed>.72){
   vec2 a=vec2(f.x+.26*f.y,f.y);
   if(length(a*vec2(1.,1.31))<.085 && a.y<.05){
    col=vec3(.98,.734,.524)*(.73+.27*step(0.,sin(7.*atan(a.y-.074,a.x))));
   }
  }
 }else{
  float cover=coarse*.56+med*.28+fleck*.10+grain*.06;
  col=mix(vec3(.225,.144,.125),vec3(.304,.246,.159),step(.35,cover));
  col=mix(col,vec3(.127,.281,.173),step(.438,cover));
  col=mix(col,vec3(.224,.396,.18),step(.58,cover));
  col*=.86+.11*grain+.15*fleck;
  vec2 g=q*1.72;
  float seed=hash(floor(g)+.13);
  vec2 f=fract(g)-.5;
  if(seed>.58){
   f.x+=f.y*(seed>.81 ? 1.0:-1.0);
   if(abs(f.x)+.61*abs(f.y)<.161){
    col=mix(vec3(.44,.33,.147),vec3(.381,.532,.193),step(.742,seed));
    col*=.7+.3*step(.0,f.x);
   }
  }
  if(grain>.987 && fleck>.8){col=vec3(.56,.42,.765);}
 }
 return col;
}

void fragment(){
	bool cap = abs(n.y)>.6;
	vec2 uv = cap ? p.xz : vec2(p.x+p.z,p.y);
	bool praia=estilo==1 || distance(tint,wall ? vec3(0.603922,0.478431,0.352941) : vec3(0.760784,0.643137,0.466667))<0.004 || distance(tint,wall ? vec3(0.323143,0.194618,0.102242) : vec3(0.539479,0.371238,0.184475))<0.004;
 bool mata=estilo==2 || distance(tint,wall ? vec3(0.372549,0.478431,0.321569) : vec3(0.498039,0.603922,0.415686))<0.004 || distance(tint,wall ? vec3(0.114435,0.194618,0.084376) : vec3(0.212231,0.323143,0.144128))<0.004;
 if(praia || mata){
  vec3 ilha_cor=ilha(uv,praia,cap);
  ALBEDO=ilha_cor;
  ROUGHNESS=1.;
  EMISSION=ilha_cor*(wall ? .131:.191);
 }else{
 vec2 unit = wall ? (cap ? vec2(2.) : vec2(1.,.52)) : vec2(1.5,1.0);
	vec2 grid=uv/unit;
	if(!cap || !wall)grid.x+=mod(floor(grid.y),2.)*.5;
	vec2 cell=floor(grid);
	vec2 local=fract(grid);
	float seed=hash(cell+0.414);
	vec2 dist=min(local,1.-local)*unit;
	float edge=min(min(dist.x,dist.y),(dist.x+dist.y-.037*seed)*.71);
	float chip=hash(floor(uv*12.));
	edge-=.022*step(.88,chip);
	float noise=hash(floor(uv*5.))*.062 + hash(floor(uv*20.))*.029;
	vec3 color = wall ? (cap? vec3(.10,.15,.21):vec3(.22,.28,.36)) : vec3(.192,.235,.276);
	color *= .84 + seed*.19 + noise;
	if(wall && !cap)color*=smoothstep(-.6,1.1,p.y)*.65+.35;
	color*=mix(.36,1.,smoothstep(.006,.027,edge));
	color+=vec3(.037,.045,.051)*step(.02,edge)*(1.-smoothstep(.03,.054,edge))*step(.5,local.y+local.x*.45);
	if(!wall && seed>.91){
		float cut=abs(local.x-.22-local.y*.23-.037*floor(local.y*6.));
		color*=1.-.25*(1.-smoothstep(.001,.014,cut))*step(local.y,.58);
	}
	if(!wall){
		float wet=smoothstep(.38,.84,hash(floor(p.xz/3.0))*.68+hash(floor(p.xz*2.0))*.23+chip*.09);
		color=mix(color,color*vec3(.47,.83,.72),wet*.69);
		color*=.78+.22*smoothstep(.0,.14,edge);
	}
	color*=tint;
	ALBEDO=color;
	ROUGHNESS=1.;
	EMISSION=color*(wall ? .085:.135);
}
}
