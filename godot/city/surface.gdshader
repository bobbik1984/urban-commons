shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform float dusk;
uniform vec2 focus;
uniform vec2 eye;
uniform float span;
uniform float slope;
varying vec3 world;
varying float cover;
void vertex(){
	world=VERTEX;
	COLOR.rgb=pow(COLOR.rgb,vec3(2.18));
	vec2 offset=UV-focus;
	float front=dot(offset,eye);
	float lateral=abs(dot(offset,vec2(-eye.y,eye.x)));
	// Only suppress foreground parcels genuinely in front of the focus corridor, never background or side walls.
	float corridor=span*.48+26.0-lateral;
	float height_block=UV2.x-max(0.0,front-span*.36-20.0)*slope;
	float margin=min(front-20.0,min(corridor,height_block));
	cover=smoothstep(-4.,6.,margin);
	// A street camera can be inside the frontage just across the road.
	if(abs(focus.y)>69. && span<50. && front>6. && lateral<span*.56+33.) cover=1.;
	if(cover>=1.0){
		VERTEX=vec3(0.,-200.,0.);
	}
}
void fragment(){
	if(cover>0. && cover>fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))))) discard;
	vec3 c=COLOR.rgb;
	vec3 n=normalize(cross(dFdx(world),dFdy(world)));
	float kind=UV2.y;
	float h=UV2.x;
	float rough=0.82;
	float spec=0.22;
	if(abs(kind-6.)<.2){
		// Landmark crowns, spires and canopies baked into the skyline mesh.
		if(c.r>.86 && c.g>.53 && c.b<.46) EMISSION=c*dusk*.75;
		rough=0.45;
		spec=0.45;
	}else if(kind>10.5){
		// Ten-foot curtain wall modules and cool, backlit curved spandrels.
		bool curved=kind>11.5;
		vec2 p=world.xz-vec2(UV.x+9.65,-UV.y-23.35);
		float bay=curved ? atan(p.y,-p.x)*4.46 : (abs(n.x)>abs(n.z)?world.z:world.x)/3.048;
		float level=world.y<45.72 ? (world.y-6.35)*8./39.37 : (world.y-45.72)*19./(h-45.72);
		float row=fract(level);
		float cell=fract(bay);
		float vertical=1.-smoothstep(.009,.023+min(.09,fwidth(bay)*.47),min(cell,1.-cell));
		float band=1.-smoothstep(.12,.147+min(.07,fwidth(level)*.42),min(row,1.-row));
		vec3 ray=reflect(normalize(world-CAMERA_POSITION_WORLD),n);
		float v=world.y+ray.y*23.;
		float skyline=25.+12.*sin(bay*.42+ray.x*2.6)+11.*sin(bay*.83+ray.z*3.);
		if(curved) skyline=31.+14.*ray.x;
		vec3 pane=mix(vec3(.043,.075,.098),vec3(.48,.67,.81),smoothstep(skyline-8.,skyline+9.,v));
		float lights=fract(sin(dot(floor(vec2(bay*.5,level)),vec2(7.41,31.2)))*381.);
		float strips=step(.42,lights)*step(6.35,world.y)*(1.-smoothstep(.012,.034,abs(row-.75)))*step(.13,cell)*step(cell,.87);
		pane+=vec3(.31,.23,.11)*lights*(.19+strips);
		if(world.y<6.35){
			pane=curved ? vec3(.39,.19,.058) : vec3(.087,.116,.124);
			band=step(5.75,world.y);
			vertical=max(vertical,1.-smoothstep(.008,.026,abs(cell-.5)));
		}
		vec3 metal=mix(vec3(.21,.26,.28),vec3(.62,.72,.77),smoothstep(0.,41.,v));
		c=mix(pane,metal,band);
		c=mix(c,vec3(.10,.134,.15),vertical*.79);
		float lobby=world.y<6.35 && curved ? .49 : .0;
		if(world.y<6.35){
			float door=step(2.92,world.y)*step(world.y,3.42);
			if(curved && door>.5){c=vec3(.12,.081,.042);lobby=0.;}
			if(curved && world.y<2.92){c*=.45;lobby*=.28;}
			if(!curved && world.y<3.6){
				c=mix(vec3(.045,.075,.093),vec3(.20,.23,.24),cell*.52);
				lobby=(.025+lights*.085)*step(.24,world.y);
				if(door>.5 || vertical>.45){c*=.4;lobby=0.;}
			}
		}
		EMISSION=(1.-vertical)*(vec3(1.,.64,.32)*(lobby*(.42+dusk)+(.16+lights*.46)*strips+step(.68,lights)*dusk*.35)*(1.-band)+vec3(.4,.7,.93)*band*float(curved)*(.10+dusk*.65));
		rough=.27;
		spec=.46;
	}else if(abs(n.y)<.8){
		bool glass=(kind>1.5 && kind<2.5) || abs(kind-5.)<.2 || abs(kind-8.)<.2;
		bool modern_curtain=abs(kind-8.)<.2;
		bool retail=modern_curtain || abs(kind-10.)<.2;
		bool grace=abs(kind-3.)<.2;
		bool dark=abs(kind-4.)<.2;
		bool deco=abs(kind-7.)<.2;
		bool chipper=abs(kind-9.)<.2;
		float variation=fract(sin(dot(UV,vec2(.036,.169)))*17.4);
		float horiz=abs(n.x)>abs(n.z)?world.z:world.x;
		float pitch=glass?1.65:(grace?2.85:(chipper?3.65:(deco?2.25:(2.35+variation*.72))));
		float floor_h=grace?3.74:(chipper?3.60:(deco?3.58:3.52));
		float floors=max(1.,floor((h-5.)/floor_h));
		vec2 tile=vec2(horiz/pitch,(world.y-5.)*floors/(h-5.0+0.001));
		vec2 f=fract(tile);
		vec2 aa=min(vec2(.24),fwidth(tile)*.65);
		vec2 edge=glass?vec2(.045,.075):(grace?vec2(.14,.16):(chipper?vec2(.15,.18):(deco?vec2(.24,.16):vec2(.22,.17))));
		vec2 mask=smoothstep(edge-aa,edge+aa+vec2(.001),min(f,1.-f));
		float opening=mask.x*mask.y;
		float glow=fract(sin(dot(floor(tile)+UV,vec2(1.12,17.13)))*122.27);
		vec3 pane=mix(vec3(.055,.09,.11),vec3(.24,.39,.46),smoothstep(0.,110.,world.y))*(.78+.33*glow);
		if(modern_curtain) pane=mix(vec3(.08,.18,.23),vec3(.34,.52,.59),smoothstep(0.,130.,world.y))*(.82+.28*glow);
		if(grace) pane=vec3(.06,.095,.115)*(.82+.25*glow);
		if(dark) pane*=.48;
		if(chipper) pane=vec3(.06,.08,.095)*(.85+.22*glow);
		if(deco) pane=mix(vec3(.06,.11,.10),vec3(.16,.24,.23),smoothstep(0.,180.,world.y))*(.82+.30*glow);

		// Street-level storefronts, double-height lobbies and Midtown awnings.
		if(retail && world.y<9.2){
			// Pale limestone/steel 2-story retail & lobby podium (Three BP / Two BP / 7 BP / 505 5th).
			c=vec3(.78,.77,.73);
			float bay=step(.055,fract(horiz/5.2));
			if(UV.x < -100. && abs(n.x)>.85) bay=1.;
			opening=bay*step(.45,world.y)*step(world.y,8.1);
			if(abs(world.y-4.46)<.17) opening=0.;
			pane=vec3(.10,.15,.17)+vec3(.18,.15,.11)*(0.35+0.65*dusk);
		}else if(grace && world.y<6.6){
			// White travertine cantilevered podium beam over recessed dark lobby glass.
			if(world.y>4.8){c=vec3(.88,.87,.82);opening=0.;}
			else{opening=step(.10,fract(horiz/4.8))*step(.35,world.y);pane=vec3(.09,.13,.15);}
		}else if(chipper && world.y<6.8){
			// Double-height pale terrazzo storefront arches/bays (The Bryant / La Pecora Bianca).
			opening=step(.14,fract(horiz/4.2))*step(.35,world.y)*step(world.y,6.0);
			pane=vec3(.11,.12,.11)+vec3(.24,.17,.09)*(0.30+0.70*dusk);
		}else if(world.y<5.4){
			// Pre-war Midtown dark bronze/black retail base & subtle awning strip.
			if(world.y>4.35 && world.y<5.15){
				c=mix(vec3(.08,.10,.11),vec3(.18,.11,.10),step(.5,variation));
				opening=0.;
			}else{
				c*=0.46;
				opening=step(.15,fract(tile.x*.62))*step(.42,world.y)*step(world.y,4.25);
				pane=mix(vec3(.08,.10,.11),vec3(.28,.22,.14),0.32+0.58*dusk);
			}
		}

		if(world.y>h-1.3) opening=0.;
		if(kind<.5 || deco){
			float cornice=min(abs(world.y-h+1.8),abs(world.y-9.2));
			if(cornice<.45){c*=cornice>.21?.77:1.22;opening=0.;}
			if(deco && world.y>9.5 && fract(tile.x/2.)<.08) c*=1.12;
			else if(world.y>9.5 && fract(tile.x/3.)<.05) c*=1.14;
		}
		if(chipper && world.y>6.8 && f.y>.16 && f.y<.36 && opening>.5){
			// Subtle black Juliette balcony rail line inside The Bryant's terrazzo bays.
			pane*=0.58;
		}
		// Broad reflected tower silhouettes stay continuous across mullions.
		// Shift with the eye, without sampling the screen or rendering another viewport.
		float ground=1.-step(retail ? 8.45 : 4.32,world.y);
		if(glass || ground>.5){
			vec3 ray=reflect(normalize(world-CAMERA_POSITION_WORLD),n);
			float u=horiz+dot(ray.xz,vec2(n.z,-n.x))*sign(n.x+n.z)*32.;
			float v=world.y+ray.y*31.;
			float col=floor(u/17.+variation);
			float skyline=12.+63.*fract(sin(col*17.3+variation)*184.2);
			float sky=smoothstep(skyline-1.,skyline+1.,v);
			float streak=smoothstep(.45,.49,abs(fract(u/17.+variation)-.5));
			vec3 reflected=mix(vec3(.037,.079,.098),vec3(.44,.66,.75),sky);
			reflected+=vec3(.09,.078,.055)*streak;
			reflected+=vec3(.04,.055,.045)*sin(v*.103+u*.07);
			pane=mix(pane,reflected,(.42+.22*float(modern_curtain))*(1.-.75*dusk));
			if(glass) c=mix(c,pane,.40);
		}
		if(ground>.5){
			// Bronze transoms, lit display niches and silhouettes behind the glazing.
			float rack=fract(horiz*.62+.05);
			float mull=1.-smoothstep(.012,.047,min(rack,1.-rack));
			float plinth=1.-smoothstep(.06,.14,world.y);
			float transom=1.-smoothstep(.03,.105,abs(world.y-2.92));
			opening*=1.-max(max(mull,transom),plinth);
			float niche=smoothstep(.15,.4,rack)*(1.-smoothstep(.66,.85,rack));
			float display=niche*smoothstep(.14,.51,world.y)*(1.-smoothstep(1.3,2.6,world.y));
			pane+=vec3(.32,.17,.055)*display*(.18+glow);
			c*=.64;
		}
		c=mix(c,pane,opening);
		if(dark && (world.y>h-3. || (world.y>63. && fract(world.y/9.)<.16))) c=vec3(.86,.48,.11);
		rough=mix(0.84,0.22,opening*(glass ? 1.0 : 0.7));
		spec=mix(0.18,0.62,opening*(glass ? 1.0 : 0.65));
		float office=fract(sin(dot(floor(tile/vec2(4.,1.))+UV,vec2(4.27,1.38)))*315.);
		float lit_win=step(.74,office*.55+glow*.45)*(.16+.46*glow);
		if(ground>.5) lit_win=(.14+.31*glow)*(.54+.46*smoothstep(.4,2.95,world.y));
		EMISSION=mix(vec3(1.,.50,.18),vec3(.73,.86,1.),smoothstep(.48,.93,office))*dusk*lit_win*opening;
	}
	ALBEDO=c;
	ROUGHNESS=rough;
	SPECULAR=spec;
}
