shader_type spatial;
// Photo-referenced Bryant Park & Midtown surface shader.
// Differentiates real-world material zones (meadow turf, compacted crushed-granite gravel,
// bluestone/granite allée slabs, interlocking granite pavers, limestone terrace, NYC concrete,
// Manhattan asphalt, ivy planting beds, timber deck, skating ice, and reflecting fountain water)
// with fwidth-filtered procedural micro-texture and distance-attenuated surface bump normals.
render_mode diffuse_lambert;
uniform float wet;
uniform float snow;
uniform int kind;
uniform bool earth;
varying vec3 world_pos;
varying vec3 world_nrm;

float hash21(vec2 p){
	vec3 q=fract(vec3(p.xyx)*0.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float vnoise(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	vec2 u=f*f*(3.0-2.0*f);
	float a=hash21(i);
	float b=hash21(i+vec2(1.0,0.0));
	float c=hash21(i+vec2(0.0,1.0));
	float d=hash21(i+vec2(1.0,1.0));
	return mix(mix(a,b,u.x),mix(c,d,u.x),u.y);
}

float fbm(vec2 p){
	float v=0.0;
	v+=0.52*vnoise(p);
	v+=0.30*vnoise(p*2.17+vec2(13.4,7.1));
	v+=0.18*vnoise(p*4.63+vec2(29.2,19.7));
	return v;
}

// Anti-aliased stone/concrete slab grid. Returns vec3(seam_mask, tile_hash, bevel_profile).
vec3 tile_pattern(vec2 p,vec2 tile_size,float stagger){
	vec2 uv=p/tile_size;
	float row=floor(uv.y);
	uv.x+=mod(row,2.0)*stagger;
	vec2 id=floor(uv);
	vec2 f=fract(uv);
	vec2 fw=max(fwidth(uv),vec2(0.0005));
	vec2 d=min(f,1.0-f);
	float clarity=1.0-smoothstep(0.18,0.52,max(fw.x,fw.y));
	vec2 seam_w=max(vec2(0.016),fw*1.25);
	vec2 j=1.0-smoothstep(vec2(0.0),seam_w,d);
	float seam=max(j.x,j.y)*clarity;
	float bevel=smoothstep(0.0,seam_w.x*2.4,d.x)*smoothstep(0.0,seam_w.y*2.4,d.y);
	return vec3(seam,hash21(id),mix(1.0,bevel,clarity));
}

// Perturbs view-space NORMAL from a scalar world heightfield without far-field shimmer.
vec3 bump_from_height(float h,float strength,vec3 base_normal){
	vec3 dpdx=dFdx(world_pos);
	vec3 dpdy=dFdy(world_pos);
	float dhdx=dFdx(h);
	float dhdy=dFdy(h);
	vec3 r1=cross(dpdy,base_normal);
	vec3 r2=cross(base_normal,dpdx);
	float det=dot(dpdx,r1);
	if(abs(det)<1e-6) return base_normal;
	vec3 grad=(r1*dhdx+r2*dhdy)/det;
	return normalize(base_normal-grad*strength);
}

void vertex(){
	world_pos=VERTEX;
	if(kind==1 || abs(NORMAL.y)>0.99) NORMAL=vec3(0.0,1.0,0.0);
	world_nrm=NORMAL;
	COLOR.rgb=pow(COLOR.rgb,vec3(2.18));
}

void fragment(){
	vec2 site=world_pos.xz;
	vec3 base=COLOR.rgb;
	float rough=0.92;
	float spec=0.14;
	float height_bump=0.0;
	float bump_strength=0.0;
	float micro_fw=length(fwidth(site));
	float close_vis=1.0-smoothstep(0.06,0.48,micro_fw);
	float mid_vis=1.0-smoothstep(0.16,0.95,micro_fw);

	if(kind==1){
		// Real Bryant Park lawn (Bryant-Park-NY.jpg & 2016-04-25 Scan014.jpg):
		// Continuous, dense, velvety organic turf with rich multi-scale grass-blade texture
		// and natural sunlit/shaded variation — no artificial soccer-field stripes.
		float edge=smoothstep(0.50,1.0,length(site/vec2(48.0,32.0)));
		float curb_wear=smoothstep(0.80,1.0,length(site/vec2(45.5,29.5)));
		float macro=fbm(site*0.065+vec2(2.1,5.7));
		float cluster=fbm(site*0.36+vec2(11.3,4.8));
		// Fine directional grass-blade tufts at multiple scales.
		float tuft=vnoise(site*1.85)*0.45+vnoise(site*5.2+vec2(3.7,8.1))*0.35+vnoise(site*13.5+vec2(17.2,2.4))*0.20;
		float blade_speck=vnoise(site*24.0);
		vec3 sunlit_grass=vec3(0.215,0.435,0.112);
		vec3 rich_emerald=vec3(0.095,0.285,0.072);
		vec3 clover_warm=vec3(0.265,0.395,0.125);
		vec3 trodden_edge=vec3(0.245,0.335,0.122);
		base=mix(sunlit_grass,rich_emerald,0.28+0.44*(1.0-macro)+0.22*edge);
		base=mix(base,clover_warm,smoothstep(0.45,0.82,cluster)*0.30);
		base=mix(base,trodden_edge,curb_wear*0.26);
		// Crisp organic blade luminance & fine fiber texture (velvety, never noisy).
		base*=mix(0.90,1.10,tuft)*mix(1.0,0.95+0.10*blade_speck,close_vis);
		height_bump=tuft*0.72+blade_speck*0.28;
		bump_strength=0.10*mid_vis+0.07*close_vis;
		rough=mix(0.95,0.60,wet);
		spec=mix(0.07,0.24,wet);
	}else if(kind==0){
		// Zone-aware park paving directly matched to Bryant Park reference photos:
		// 1) Lawn-perimeter walkways (2016-04-25 Scan014 & Bryant-Park-NY): compacted pale crushed-granite gravel.
		// 2) Ping-pong area (WP_20160310_14_22_03): small interlocking cool-grey granite block pavers + gravel margin.
		// 3) Tree allées & Fountain Plaza (WP_20160113_12_47_02 & Scan027): large cool slate-grey bluestone slabs.
		// 4) Fifth Avenue NYPL terrace (2016-03-16 Scan036): broad architectural pale granite/limestone bands.
		float in_lawn_gravel=smoothstep(46.0,43.0,abs(site.x-3.0))
			*smoothstep(25.2,26.8,abs(site.y))
			*smoothstep(35.8,33.6,abs(site.y));
		float in_ping_pavers=smoothstep(-48.0,-45.0,site.x)*smoothstep(-25.0,-28.0,site.x)
			*smoothstep(-64.0,-61.0,site.y)*smoothstep(-53.0,-55.5,site.y);
		float in_fifth=smoothstep(163.0,169.0,site.x);

		// Base A: Large cool slate-grey bluestone/granite flags (tree allées & fountain plaza).
		vec3 slab=tile_pattern(site,vec2(1.24,0.92),0.5);
		float patina=fbm(site*0.095+vec2(11.0,3.5));
		float stone_g=fbm(site*2.1);
		vec3 bluestone=base*vec3(0.87,0.89,0.92);
		bluestone*=mix(vec3(0.94,0.96,1.0),vec3(1.04,1.02,0.97),slab.y);
		bluestone*=(0.90+0.16*slab.y)*(0.92+0.15*patina);
		bluestone*=1.0+(stone_g-0.5)*0.11;
		bluestone*=1.0-0.22*slab.x;
		float h_stone=slab.z*0.7+stone_g*0.3;

		// Base B: Compacted crushed-granite French park gravel (fine rolled dusty pale warm-grey grit).
		float g_macro=fbm(site*0.22+vec2(4.7,9.3));
		float g_med=vnoise(site*2.6);
		float g_pebble=vnoise(site*9.5)*0.55+vnoise(site*22.0)*0.45;
		vec3 gravel=mix(vec3(0.58,0.555,0.51),vec3(0.67,0.645,0.595),g_macro);
		gravel*=0.95+0.10*g_med;
		gravel*=1.0+(g_pebble-0.5)*0.11*(0.35+0.65*close_vis);
		float h_gravel=g_pebble*0.65+g_med*0.35;

		// Base C: Small interlocking cool-grey granite block pavers (ping-pong / 42nd St edge).
		vec3 blk=tile_pattern(site,vec2(0.42,0.24),0.5);
		vec3 pavers=base*vec3(0.82,0.84,0.87)*(0.88+0.20*blk.y)*(1.0-0.26*blk.x);
		pavers*=1.0+(stone_g-0.5)*0.10;
		float h_paver=blk.z*0.75+stone_g*0.25;

		// Base D: Broad Fifth Avenue architectural granite bands (2016-03-16 Scan036).
		vec3 band=tile_pattern(site,vec2(1.68,1.18),0.0);
		vec3 fifth_stone=base*vec3(0.95,0.94,0.91)*(0.92+0.13*band.y)*(0.94+0.11*patina)*(1.0-0.18*band.x);
		fifth_stone*=1.0+(stone_g-0.5)*0.09;

		base=mix(bluestone,fifth_stone,in_fifth);
		base=mix(base,gravel,in_lawn_gravel);
		base=mix(base,pavers,in_ping_pavers);

		height_bump=mix(h_stone,h_gravel,in_lawn_gravel);
		height_bump=mix(height_bump,h_paver,in_ping_pavers);
		bump_strength=mix(0.055,0.085,in_lawn_gravel)*mid_vis+0.045*close_vis;
		rough=mix(0.86,0.96,mix(stone_g,1.0,in_lawn_gravel));
		spec=mix(0.18,0.08,in_lawn_gravel);
	}else if(kind==4){
		// East Terrace limestone slabs & crisp light-grey granite lawn curbs.
		vec2 uv_p=abs(world_nrm.y)>0.6 ? site : vec2(world_pos.x+world_pos.z,world_pos.y);
		vec3 t=tile_pattern(uv_p,vec2(1.42,0.94),0.5);
		float stone_grain=fbm(uv_p*1.7);
		float blotch=fbm(uv_p*0.14+vec2(5.1,8.3));
		base*=mix(vec3(0.94,0.95,0.98),vec3(1.04,1.01,0.96),t.y);
		base*=(0.92+0.13*t.y)*(0.94+0.11*blotch);
		base*=1.0+(stone_grain-0.5)*0.10;
		base*=1.0-0.18*t.x;
		height_bump=t.z*0.65+stone_grain*0.35;
		bump_strength=0.055*mid_vis;
		rough=mix(0.82,0.93,stone_grain);
		spec=0.20;
	}else if(kind==2){
		// Authentic NYC 5-foot (1.52m) weathered concrete sidewalk flags.
		vec3 t=tile_pattern(site,vec2(1.52,1.52),0.0);
		float grit=fbm(site*1.8+vec2(2.3,7.7));
		float grime=fbm(site*0.11+vec2(19.1,4.4));
		base*=vec3(0.92,0.92,0.91);
		base*=(0.91+0.14*t.y)*(0.91+0.16*grime);
		base*=1.0+(grit-0.5)*0.10+(vnoise(site*10.0)-0.5)*0.06*close_vis;
		base*=1.0-0.22*t.x;
		height_bump=t.z*0.6+grit*0.4;
		bump_strength=0.05*mid_vis;
		rough=0.90;
		spec=0.14;
	}else if(kind==3){
		// Midtown Manhattan dark weathered asphalt (IMG_9025_DNG & Scan036).
		float agg=fbm(site*3.2);
		float fine=vnoise(site*16.0);
		float patch_n=fbm(site*0.09+vec2(8.2,15.6));
		float track=0.5+0.5*sin(site.y*1.25)*sin(site.x*0.05);
		base*=0.58;
		base*=(0.89+0.18*patch_n)*(0.95+0.08*track);
		base*=1.0+(agg-0.5)*0.14+(fine-0.5)*0.11*close_vis;
		height_bump=agg*0.5+fine*0.5;
		bump_strength=0.16*close_vis;
		rough=mix(0.75,0.88,agg);
		spec=0.24;
	}else if(kind==5){
		// Winter timber deck: staggered warm cedar planks with wood grain.
		vec3 t=tile_pattern(site,vec2(1.95,0.24),0.37);
		float grain=vnoise(vec2(site.x*1.2,site.y*14.0));
		base=mix(base,vec3(0.45,0.33,0.21),0.44);
		base*=(0.89+0.19*t.y)*(0.94+0.12*grain);
		base*=1.0-0.24*t.x;
		height_bump=t.z*0.7+grain*0.3;
		bump_strength=0.14*mid_vis;
		rough=0.86;
		spec=0.16;
	}else if(kind==6){
		// Winter skating ice: glacial blue-white with curved skate-blade etch swirls.
		float swirl=fbm(site*0.42+vec2(sin(site.y*0.35),cos(site.x*0.35)));
		float etch=vnoise(site*3.6);
		base=mix(base,vec3(0.68,0.82,0.88),0.38+0.25*swirl);
		base*=0.94+0.10*etch;
		rough=mix(0.14,0.28,swirl);
		spec=0.68;
	}else if(kind==7){
		// Lush English ivy groundcover & mulched garden beds (WP_20160113_12_47_02 & Scan014).
		float clod=fbm(site*2.4);
		float leaf=vnoise(site*8.0)*0.6+vnoise(site*18.0)*0.4;
		float bed_patch=fbm(site*0.38+vec2(3.1,12.4));
		float dry_leaf=smoothstep(0.79,0.88,vnoise(site*6.2+vec2(19.0,5.0)));
		vec3 soil=vec3(0.13,0.095,0.065);
		vec3 ivy_deep=vec3(0.055,0.165,0.068);
		vec3 ivy_lit=vec3(0.165,0.31,0.105);
		vec3 leaf_tan=vec3(0.38,0.27,0.15);
		float cover=smoothstep(0.24,0.62,bed_patch*0.65+clod*0.35);
		base=mix(soil*(0.85+0.3*clod),mix(ivy_deep,ivy_lit,leaf),cover);
		base=mix(base,leaf_tan,dry_leaf*0.42);
		height_bump=leaf*0.7+clod*0.3;
		bump_strength=0.22*mid_vis;
		rough=mix(0.92,0.68,cover*leaf);
		spec=mix(0.08,0.22,cover);
	}else if(kind==8){
		// Josephine Shaw Lowell Fountain basin: dark bronze-stone reflecting water with gentle ripples.
		float r=length(site-vec2(-49.0,0.0));
		float ripple=sin(r*4.8-TIME*2.5)*0.5+0.5;
		float shimmer=vnoise(site*2.8+vec2(TIME*0.22,-TIME*0.16));
		base=mix(vec3(0.10,0.22,0.24),vec3(0.24,0.42,0.43),0.38+0.38*ripple+0.24*shimmer);
		height_bump=ripple*0.6+shimmer*0.4;
		bump_strength=0.14*mid_vis;
		rough=mix(0.08,0.20,shimmer);
		spec=0.78;
	}else if(kind==9){
		// Carved rosy-tan granite fountain monument (Bryant-Park-NY.jpg).
		vec2 uv_f=abs(world_nrm.y)>0.6 ? site : vec2(world_pos.x+world_pos.z,world_pos.y);
		float grain=fbm(uv_f*2.6);
		base=mix(vec3(0.46,0.38,0.32),vec3(0.62,0.52,0.43),grain);
		base*=mix(0.86,1.04,smoothstep(0.0,2.5,world_pos.y));
		height_bump=grain;
		bump_strength=0.14*mid_vis;
		rough=0.84;
		spec=0.22;
	}

	if(earth){
		if(wet>0.01 && kind!=8){
			float puddle=smoothstep(0.48,0.72,fbm(site*0.18+vec2(7.3,2.9)))*wet;
			base*=1.0-0.24*wet-0.14*puddle;
			rough=mix(rough,0.14,puddle*0.88+wet*0.38);
			spec=mix(spec,0.65,puddle*0.88+wet*0.32);
			bump_strength*=1.0-puddle*0.8;
		}
		if(snow>0.01){
			float drift=fbm(site*0.16+vec2(14.0,6.2));
			vec3 snow_col=mix(vec3(0.73,0.80,0.90),vec3(0.87,0.91,0.96),drift);
			float cover=snow*(kind==3 ? 0.52 : 0.86);
			base=mix(base,snow_col,cover);
			rough=mix(rough,0.78,cover);
			bump_strength*=1.0-cover*0.6;
		}
	}

	if(bump_strength>0.005){
		vec3 wn=bump_from_height(height_bump,bump_strength,normalize(world_nrm));
		NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.0)).xyz);
	}
	ALBEDO=base;
	ROUGHNESS=rough;
	SPECULAR=spec;
}
