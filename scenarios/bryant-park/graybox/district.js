'use strict'
// Geometry is built at load time from the local 2D street map. Coordinates are in metres.
function createDistrict(map,emit){
 const stone=0xe4d9c4, light=0xf4e7ce, gold=0xeab455, dark=0x354548, bronze=0x846245
 const steel=0x859999, pine=0x276154, glass=0x779fa8, ink=0x303740, red=0xbc5e46
 const tau=Math.PI*2
 let seed=93041
 function random(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
 const pick=colors=>colors[Math.floor(random()*colors.length)]
 let xy=[],indices=[]
 function flush(name,bounds){
   if(!indices.length)return
   const data=new Float32Array(xy),colors=new Uint32Array(data.buffer)
   for(let i=3;i<xy.length;i+=4)colors[i]=xy[i]
   emit('District.'+name,data,new Uint32Array(indices),bounds)
   xy=[];indices=[]
 }
 function face(points,c,style=0){
   const base=xy.length/4
   const paint=((c>>16)&255)|(c&65280)|((c&255)<<16)|(style<<24)
   for(const p of points)xy.push(p[0],p[1],p[2],paint)
   for(let i=2;i<points.length;i++)indices.push(base,base+i-1,base+i)
 }
 const rect=(x,y,w,d)=>[[x-w/2,y-d/2],[x+w/2,y-d/2],[x+w/2,y+d/2],[x-w/2,y+d/2]]
 function sides(a,b,z,t,c,style=0){
   for(let i=0;i<a.length;i++){
     const j=(i+1)%a.length
     face([[...a[i],z],[...a[j],z],[...b[j],t],[...b[i],t]],c,style)
   }
 }
 function solid(loop,z,t,c,style=0,roof=c){
    sides(loop,loop,z,t,c,style)
    face(loop.map(p=>[...p,t]),roof)
 }
 function box(x,y,z,w,d,h,c,style=0,roof=c){
    solid(rect(x,y,w,d),z,z+h,c,style,roof)
 }
 function disk(x,y,z,r,h,c,n=10,r2=r){
   const circle=radius=>Array.from({length:n},(_,i)=>[x+radius*Math.cos(i*tau/n),y+radius*Math.sin(i*tau/n)])
   const a=circle(r),b=circle(r2)
   sides(a,b,z,z+h,c)
   face(b.map(p=>[...p,z+h]),c)
 }
 function patch(loops,tri,z,t,c,style=0,roof=c){
    for(const loop of loops)sides(loop,loop,z,t,c,style)
    for(const f of tri)face(f.map(p=>[...p,t]),roof)
 }
 // City fabric. Facade styles are sent as compact material IDs to the window shader.
 for(const [key,height,year,loops,cap,point] of map.buildings){
   const id=Number(key),h=height||18
   const xs=loops[0].map(p=>p[0]),ys=loops[0].map(p=>p[1])
   const l=Math.min(...xs),r=Math.max(...xs),s=Math.min(...ys),n=Math.max(...ys)
   const x=(l+r)/2,y=(s+n)/2,w=r-l,d=n-s
   const modern=year>=1950||h>145
   const wall=modern?pick([0x95b5bd,0x8ca4aa,0x9ab4b4,0x71939e]):pick([0xd2b897,0xc7b9a6,0xe0cdb2,0xb58368,0xbca491,0xd7c5ad])
   const roof=pick([0xa49785,0xb6afa2,0x9c9c95])
   function tower(X,Y,W,D,base,top,c,style=1,trim=stone){
     box(X,Y,base,W,D,top-base,c,style,roof)
     box(X,Y,top-.55,W+.52,D+.52,.55,trim)
     box(X,Y,top,W-.42,D-.42,.09,roof)
   }
   if(id===2570){ // American Radiator Building, West 40th Street
     patch(loops,cap,-.43,48,ink,3,bronze)
     for(const [z,t,W,D] of [[48,65,16,23],[65,75,14,18],[75,84,12,14],[84,91,9,11],[91,h,6,8]]){
       tower(x,y+3,W,D,z,t,ink,3,gold)
       for(const sign of [-1,1])for(const side of [-1,1]){
         box(x+sign*(W/2-.56),y+3+side*(D/2-.46),z,1.5,1.3,t-z+.7,ink)
         box(x+sign*(W/2-.56),y+3+side*(D/2-.46),t-2,1.52,1.32,3.6,gold)
       }
     }
     for(let j=-3;j<=3;j++){
       box(x+j*2.12,n+.01,.1,.28,.27,46,ink)
       box(x+j*2.12,n+.12,5,.34,.3,1.1,gold)
     }
     box(x,n+1,3.5,6.2,2.4,.29,gold)
     box(x,n+.3,4,6.6,.5,.64,ink)
   }else if(id===151046){ // Two Bryant Park, new glazing on a much older frame
     patch(loops,cap,9,h,0x9ec1ca,2,steel)
     box(x,y,0,w-1,d-1,9.14,0x50676b)
     for(let u=l+.6;u<r;u+=3.1){
       box(u,s,-.4,.31,.57,9.41,steel)
       box(u,s-.28,8.93,.18,.25,h-9,0xb2c6c7)
     }
     for(const sign of [-1,1]){
       const v=sign<0?s:n
       box(x,v,9,w,.79,.55,0xbcd2d1)
       box(x+5,v+sign*.45,0,12,.52,8.97,0x314c54)
       box(x+5,v+sign*1.2,8.44,12.9,2.9,.42,light)
       for(let j=-3;j<=3;j++)box(x+5+1.8*j,v+sign*.78,0,.12,.17,8.44,steel)
       for(let j=-1;j<=1;j++)box(x+5+3*j,v+sign*.9,-.38,2.64,.31,3.51,0x87a3a2)
     }
     box(x,y,h,25,10,4,steel)
   }else if(id===53917){ // Grace Building, curved north and south walls
     const ring=z=>rect(17.5,128,65,31+27*Math.pow(Math.max(0,1-z/54),3))
     let prev=0
     for(const z of [2,4,7,11,16,22,29,37,46,54,h]){
       sides(ring(prev),ring(z),prev,z,0xece5d7,4)
       prev=z
     }
     box(17.5,128,h-1,65.35,31.5,1,light)
     box(17.5,128,h,59,25,.25,roof)
     box(17.5,128,h+.25,41,17,3,stone)
   }else if(id===709316){ // 500 Fifth Avenue
     patch(loops,cap,-.43,40,stone,1,roof)
     for(const [z,t,W,D] of [[40,64,54,29],[64,91,44,26],[91,132,34,24],[132,177,27,22],[177,200,24,20],[200,h,21,17]]){
       tower(r-W/2-(z>91?3:0),y,W,D,z,t,0xd8c4a6,5,light)
     }
   }else if(id===1284739){ // The Bryant
     tower(x,y,w,d,-.43,46,stone,6)
     tower(x,y-1.5,w-2,d-5,46,99,stone,6)
     tower(x,y-1.5,w-7,d-8,99,h,stone,6)
   }else if(id===1213537){ // One Bryant Park, podium, faceted tower and mast
     patch(loops,cap,-.43,26,0x97b8bd,2,roof)
     const rings=[
       [[-190,104],[-141,104],[-119,114],[-119,147],[-131,156],[-190,156]],
       [[-188,105],[-161,105],[-121,121],[-121,148],[-148,155],[-188,155]],
       [[-183,109],[-173,109],[-127,130],[-127,148],[-164,151],[-183,151]]]
     sides(rings[0],rings[1],26,150,0x84aab8,2)
     sides(rings[1],rings[2],150,h,0xa1c3cc,2)
     face(rings[2].map(p=>[...p,h]),steel)
     disk(-172,144,h,1,88,light,8,.14)
     box(-206,128,26,30,35,7,steel)
   }else if(id===1260324){ // 7 Bryant Park, concave corner and floating canopy
     function scoop(radius){
       const ring=[[l,s],[r,s]]
       for(let j=0;j<=12;j++)ring.push([r-radius*Math.sin(tau*j/48),n-radius*Math.cos(tau*j/48)])
       return [...ring,[l,n]]
     }
     sides(scoop(14),scoop(1),-.43,47,0x81a9b3,2)
     sides(scoop(1),scoop(12),47,h,0x81a9b3,2)
     const top=scoop(12)
     for(let i=1;i<top.length-1;i++)face([[l,s,h],[...top[i],h],[...top[i+1],h]],steel)
     disk(r-3,n-3,6.2,7,.67,light,36,7.5)
     disk(r-3,n-3,6.87,7.5,.22,steel,36,7.2)
   }else{
     patch(loops,cap,-.43,h,wall,modern?2:year<1915?1:5,roof)
     for(const line of loops)sides(line,line,h-.66,h+.1,modern?steel:light)
     const [a,b]=point
     if(w>10&&d>10&&h>15){
       box(a,b,h,Math.min(w*.45,13),Math.min(d*.45,9),3.75,modern?steel:stone)
       for(const k of [-1,1])disk(a+k*1.5,b,h+3.76,1,.3,dark)
       if(!modern&&random()>.43){
         for(const j of [-1,1])box(a+j*1.4,b,h+3.8,.28,2.4,2,bronze)
         disk(a,b,h+5.8,1.97,3.5,bronze)
         disk(a,b,h+9.3,2.15,1.55,dark,12,.03)
       }
     }
   }
   const front=s>91&&s<103&&x>-90&&x<205?-1:n<-86&&n>-92&&x>-89&&x<201?1:0
   if(front&&![53917,2570,151046].includes(id)){
     const edge=front===1?n:s
     for(let i=0;i<Math.floor(w/7);i++){
       const xx=l+4+i*7
       const fabric=pick([pine,red,0x455767,0xc89761,stone])
       box(xx,edge+front*.12,-.37,5.65,.28,3.65,dark)
       for(const k of [-1,0,1])box(xx+k*1.78,edge+front*.27,-.18,1.6,.1,2.89,pick([0x8ca9aa,0x5a767a,0xdcb783]))
       box(xx,edge+front*.71,3.22,5.97,1.48,.38,fabric)
       box(xx,edge+front*1.43,3.11,5.98,.08,.11,light)
     }
   }
   flush('B'+key,{x,y,w,d,h:h+(id===1213537?90:10)})
 }
 // Replace the limited v01 road slab with the complete map, at the same datum.
 box(30,0,-1.1,680,510,.52,0xc3baab)
 for(const [loops,cap] of map.roads)patch(loops,cap,-.59,-.56,0x838b8a)
 for(const [loops,cap] of map.walks)patch(loops,cap,-.57,-.39,0xd9d1be)
 flush('Streets')
 const paint=0xf4edd5
 function car(x,y,vertical,bus=false){
   const c=bus?0xede8dd:pick([0xf3aa34,0xe49a26,0xf1ebdc,0x4b6065,0x697679,0xb75e4e,0xf9b136])
   const length=bus?11.6:4.6,width=bus?2.5:1.93
   function part(u,v,z,a,b,h,color){
     if(vertical)box(x+v,y+u,z,b,a,h,color)
     else box(x+u,y+v,z,a,b,h,color)
   }
   part(0,0,-.38,length,width,.75,c)
   part(0,0,.37,bus?length-.15:2.69,width-.19,bus?1.72:.63,0x435c66)
   part(0,0,bus?2.09:1,bus?length:2.27,width-.2,.12,c)
   if(bus){
     for(let i=-5;i<=5;i++)part(i,0,.45,.083,width-.12,1.61,light)
     part(0,0,-.03,length,2.54,.31,0x33658a)
     part(.5,0,2.23,5,1.67,.23,steel)
   }else{
     part(.11,0,.37,.14,width-.11,.63,c)
     if(c===0xf3aa34||c===0xf9b136)part(0,0,1.12,.62,.74,.22,light)
   }
   for(const j of [-1,1])for(const a of [-1,1]){
      part(a*length*.32,j*width*.48,-.54,.66,.22,.54,ink)
      part(a*length*.5,j*.61,.02,.063,.37,.2,a>0?light:red)
   }
 }
 for(const [x,width] of [[-98,21],[216,18]]){
   for(let y=-224;y<233;y+=6){
      for(const shift of [-4,0,4])box(x+shift,y,-.548,.115,2.65,.01,paint)
      if(x<0&&Math.abs(y)<70){
        box(x-9.1,y,-.548,2.5,6,.012,0x7b9f89)
        box(x-7.8,y,-.548,.14,6,.016,paint)
      }
   }
   for(let y=-219;y<230;y+=10){
     if([83,-80,169,-158,1].some(k=>Math.abs(y-k)<17))continue
     car(x+pick([-5.8,-2,2,5.9]),y,true)
   }
   for(const y of [-80,83,-158,169]){
     for(const sign of [-1,1]){
       for(let j=0;j<Math.floor(width/1.2);j++)
         box(x-width/2+.62+j*1.2,y+sign*(Math.abs(y-83)<1?10.5:8),-.53,.63,4,.018,paint)
       for(let j=0;j<(y===83?13:9);j++)
         box(x+sign*(width/2+2.35),y-(y===83?7.1:4.7)+j*1.16,-.53,4,.6,.018,paint)
       const u=x+sign*(width/2+1.4),v=y+(y===83?10:7)*sign
       disk(u,v,-.43,.135,5.84,0x545d58)
       box(u-sign*2.6,v,5.36,5.46,.13,.13,dark)
       box(u-sign*5,v,4.17,.59,.39,1.3,0xe9a336)
       for(let j=0;j<3;j++)disk(u-sign*5,v+.2,4.26+.38*j,.138,.23,j===2?red:ink,8)
       box(u,v,3.26,2.22,.2,.46,pine)
       box(u,v,3.79,.22,1.87,.36,pine)
     }
   }
 }
 for(const y of [-80,83,169,-158]){
   for(let x=-285;x<345;x+=6){
     if(Math.abs(x+98)<15||Math.abs(x-216)<14)continue
     box(x,y,-.543,2.53,.115,.014,paint)
     if(y===83)for(const off of [-3.63,3.63])box(x,y+off,-.54,2.6,.11,.012,paint)
     if(random()<.42)car(x,y+pick([-1.94,1.94]),false)
   }
 }
 car(-57,77.05,false,true);car(-89.3,45,true,true)
 flush('Traffic')
 for(const [x,y] of map.trees){
    disk(x,y,-.39,.175,5.5,bronze,7,.094)
 }
 flush('Trunks')
 for(const [x,y] of map.trees){
    const c=pick([0x749571,0x9bb076,0x819d78,0x91b179]),z=4+random()
    disk(x,y,z-1.95,.97,2.15,c,8,2.4)
    disk(x,y,z+.2,2.4,2.26,c,8,1.3)
    disk(x,y,z+2.46,1.3,.55,c,8,.2)
 }
 flush('Leaves')
 for(const [x,y,type,station] of map.subway){
   const east=station==='5 Av',alongY=Math.abs(x+114)<5
   const z=(y>60&&y<75&&x>-86&&x<200)||Math.abs(y+72)<2&&x>-80?0:-.385
   function part(u,v,t,w,d,h,c){
     if(alongY)box(x+v,y+u,z+t,d,w,h,c)
     else box(x+u,y+v,z+t,w,d,h,c)
   }
   if(type==='Stair'){
     const pavilion=x<-110&&y>94
     part(0,0,.025,5.76,2.18,.033,ink)
     for(let j=0;j<9;j++)part(-2.55+j*.33,0,.06,.19,1.9,.025,0x9b9889-j*0x090908)
     for(const sign of [-1,1]){
       part(0,sign*1.11,0,5.9,.16,.29,pine)
       for(let j=0;j<=18;j++)part(-2.87+j*.32,sign*1.11,.26,.068,.068,.87,pine)
       part(0,sign*1.11,1.13,5.87,.13,.12,dark)
       part(-2.8,sign*1.11,0,.135,.135,2.65,pine)
       part(-2.8,sign*1.11,2.65,.37,.37,.22,light)
       part(-2.8,sign*1.11,2.87,.38,.38,.22,0x389365)
       if(pavilion){
         part(0,sign*1.19,1.25,6.11,.072,1.82,0x90b8c0)
         for(let k=-3;k<=3;k++)part(k,sign*1.19,.2,.09,.09,3,steel)
       }
     }
     if(pavilion)part(0,0,3.12,6.5,2.76,.18,glass)
     part(2.83,0,.16,.2,2.2,1.14,pine)
     part(.84,1.22,.42,2.97,.11,.68,ink)
     part(.84,1.285,.91,2.82,.015,.079,light)
     for(let i=0;i<(east?1:4);i++)part(-.31+i*.35,1.284,.54,.24,.04,.24,east?0xa16fb1:0xea8833)
   }else if(type==='Elevator'){
     part(0,0,0,2.7,2.6,3.08,glass)
     part(0,0,3.08,3,2.86,.25,steel)
   }else{
     part(0,0,0,.19,.17,2.6,dark)
     part(0,0,2.2,1.8,.19,.62,ink)
     part(0,0,2.76,1.8,.22,.06,light)
   }
 }
 for(const [x,y] of map.bus){
    disk(x,y,-.39,.07,3.32,dark)
    box(x,y,2.2,.58,.13,.78,0x346d96)
    box(x,y,2.89,.62,.15,.129,light)
 }
 flush('Transit')
 // Library elevations. Stylized bays sit just beyond the retained v01 massing.
 function arch(x,y,z,width,height){
   const r=width/2
   box(x,y,z,.18,width,height-r,0x46545a)
   const curve=(theta,distance)=>[x+.14,y+Math.cos(theta)*distance,z+height-r+Math.sin(theta)*distance]
   for(let i=0;i<14;i++){
     const a=i*tau/28,b=a+tau/28
     face([[x+.14,y,z+height-r],curve(a,r),curve(b,r)],0x46545a)
     face([curve(a,r),curve(b,r),curve(b,r+.32),curve(a,r+.32)],light)
   }
   for(const side of [-1,1]){
     box(x+.1,y+side*r,z,.43,.33,height-r,light)
     box(x+.24,y+side*r*.36,z,.09,.105,height-.23,steel)
   }
   for(let t=1.45;t<height-r;t+=1.65)box(x+.18,y,z+t,.16,width,.1,steel)
   box(x+.12,y,z-.21,.58,width+.56,.36,light)
 }
 for(const c of [-7.5,1,9.5]){
   arch(179.3,c,1.93,6.45,15.8)
   box(179.65,c,1.95,.31,5.6,4.55,bronze)
   for(const j of [-1,0,1])box(179.9,c+j*1.62,2,.19,1.46,4.17,ink)
 }
 for(const side of [-1,1]){
   for(let j=0;j<5;j++)arch(170.18,side*(24.3+j*5.32),5.84,3.95,12.18)
   for(let j=0;j<6;j++){
     const y=side*(21.61+j*5.32)
     disk(170.73,y,4.2,.52,14.5,stone,10,.43)
     disk(170.73,y,18.7,.74,.79,light)
     box(170.73,y,4,1.6,1.6,1.18,stone)
   }
   for(const z of [3.8,19.65,20.42,23.8,27.6])box(170.4,side*37,z,1.63,40,.43,light)
   box(178.3,side*15.55,2,2.21,2.76,18.46,stone)
   for(const x of [180.7,191]){
     disk(x,side*17.6,0,.21,5.21,dark)
     disk(x,side*17.6,5.2,.56,.91,light)
   }
   for(let j=0;j<12;j++){
     box(193,side*(22+j*2.51),0,1.45,2.2,.95,stone)
     box(193,side*(22+j*2.51),.95,1.55,2.34,.17,light)
   }
   for(let j=0;j<12;j++){
     const x=91+j*6.7
     box(x,side*59.7,5,3.66,1.16,10.5,0x59686a)
     box(x,side*60.26,5,.23,.36,10.5,stone)
     box(x,side*59.75,16,4.38,1.55,.65,stone)
     box(x,side*59.7,20,3.66,1.16,2.63,steel)
   }
   for(const z of [4.2,18.2,24.28,27.7])box(128.3,side*59.44,z,82.9,2.02,.5,light)
 }
 box(178.7,1,19.97,2.3,35.5,1.26,stone)
 box(178.66,1,21.86,2.6,36.1,.42,light)
 for(let i=-7;i<=7;i++)box(179.14,1+i*2.3,19.37,.71,1.12,.59,light)
 for(let i=-6;i<=6;i++){
   box(132.2,i*6.4,38.19,15.27,5.56,.4,0xb2c2be)
   for(let j=-2;j<=2;j++)box(132.2+j*3.32,i*6.4,38.6,.13,5.6,.11,light)
 }
 flush('LibraryDetail')
 // Street furniture, street lights and a few planted seating edges
 for(const y of [-86.3,92.65]){
   for(let x=-69;x<=190;x+=22){
     if(map.subway.some(([a,b])=>Math.hypot(a-x,b-y)<4))continue
     disk(x,y,-.4,.105,5.47,dark)
     box(x,y-Math.sign(y)*.92,5,.12,2,.15,dark)
     box(x,y-Math.sign(y)*1.85,4.84,.42,.9,.22,light)
     box(x+2,y,-.39,1.9,.82,.64,stone)
     disk(x+1.6,y,.25,.46,.62,0x608259,8,.31)
     disk(x+2.3,y,.25,.51,.68,0x75935f,8,.33)
     disk(x-1.35,y,-.38,.34,1.08,dark)
     disk(x-1.35,y,.69,.36,.088,steel)
   }
 }
 for(const [x,y] of [[-112,95],[-84,93],[-111,71],[-85,74],[-110,-72],[-85,-73],[-112,-88],[-83,-87]]){
   const z=x>-87&&Math.abs(y)<75?0:-.38
   disk(x,y,z,.11,3.65,dark)
   box(x,y,z+2.35,.61,.55,.71,0xdf962d)
   box(x+.32,y,z+2.44,.064,.51,.48,ink)
   box(x,y,z+3.06,.26,2.23,.39,pine)
   for(let j=-1;j<2;j++)box(x+.14,y+.45*j,z+3.23,.025,.33,.077,light)
   disk(x+1.4,y,z,.37,.97,0x475859)
   disk(x+1.4,y,z+.98,.39,.16,dark)
 }
 // Slender mullions and lettering bands at the corner of One Bryant Park
 for(let y=100;y<156;y+=2.56){
   box(-114.9,y,-.36,.5,.22,9.24,steel)
 }
 box(-114.3,110,5.45,2.52,21,.33,steel)
 for(let x=-136;x<-117;x+=4){
   box(x,96.1,-.39,2.95,1.46,.59,steel)
   disk(x,96.1,.2,.8,.92,0x547353,10,.42)
   for(let j=-2;j<=2;j++)disk(x+j*.37,96.1,.78,.22,.29,pick([light,0xeb9773,0xeec68b]))
 }
 flush('Furniture')
 function walker(x,y,z,dx,dy){
   const cloth=pick([pine,red,light,gold,0x58778d,0x805448,0x436477,0xc7977e])
   for(const i of [-1,1]){
     box(x+i*dx,y+i*dy,z,.142,.16,.84,dark)
     box(x+i*dx,y+i*dy+.04,z,.15,.232,.1,ink)
     box(x+i*.198,y,z+.87,.11,.127,.42,cloth)
   }
   disk(x,y,z+.78,.167,.59,cloth,7,.22)
   disk(x,y,z+1.39,.143,.242,0xc08c6a,8)
   disk(x,y,z+1.61,.161,.12,bronze,8,.096)
   if(random()<.29)box(x+.29,y,z+.56,.18,.31,.33,stone)
 }
 for(const [x,y,along] of [[-110.8,99,1],[-123,93.8,0],[-82,92.48,0],[-111,61,1],[-87,-87,0],[-111,-105,1]]){
   for(let j=0;j<12;j++){
     const a=j*1.13+random()*.55,b=random()*2.32
     walker(x+(along?b:a),y+(along?a:b),-.37,.097,.105)
   }
 }
 for(let j=0;j<11;j++)walker(-112.36+random()*2.8,76.5+j*1.29,-.51,.089,.126)
 for(const [x,y] of [[188,4],[193,-6],[191,9],[197,1],[187,-7],[198,-17],[187,14]]){
   for(let j=0;j<4;j++)walker(x+1.2*Math.sin(j*1.65),y+1.2*Math.cos(j*1.65),.032,.08,.094)
 }
 // Sidewalk activity, independent of the high-peak winter scenario.
 for(const [y,z] of [[-87,-.385],[94,-.385],[71,.018],[-71,.018]]){
   for(let x=-77;x<195;x+=7+random()*7){
     if(map.subway.some(([a,b])=>Math.hypot(a-x,b-y)<4))continue
     const b=y+random()*.82
     walker(x,b,z,.086,.095)
   }
 }
 flush('Walkers')
}
