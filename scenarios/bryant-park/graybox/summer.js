'use strict'
// Summer rendering layer. Derive all anchors from the metre-space park buffers.
// A fixed seed keeps the placement stable when changing camera and season.
function summerScene(gl,upload){
 const tau=Math.PI*2,{sin,cos,sqrt}=Math
 let seed=12404
 const rnd=()=>((seed=Math.imul(1664525,seed)+1013904223)>>>0)/4294967296
 const pick=list=>list[Math.floor(rnd()*list.length)]
 const cross=([x,y,z],[a,b,c])=>[y*c-z*b,z*a-x*c,x*b-y*a]
 const unit=v=>{const n=Math.hypot(...v)||1;return v.map(x=>x/n)}
 const plus=(a,b,k=1)=>[a[0]+b[0]*k,a[1]+b[1]*k,a[2]+b[2]*k]
 const sub=(a,b)=>plus(a,b,-1)
 function center(v,first,count){
   let x=0,y=0,z=0
   for(let j=first*4;j<(first+count)*4;j+=4){x+=v[j];y+=v[j+1];z+=v[j+2]}
   return [x/count,y/count,z/count]
 }
 function canvas2d(w){
   const c=document.createElement('canvas')
   c.width=c.height=w
   return c.getContext('2d')
 }
 function texture(index,ctx,repeat=false){
    gl.activeTexture(gl.TEXTURE0+index)
    gl.bindTexture(gl.TEXTURE_2D,gl.createTexture())
    gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,ctx.canvas)
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR)
    for(const axis of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])
      gl.texParameteri(gl.TEXTURE_2D,axis,repeat?gl.REPEAT:gl.CLAMP_TO_EDGE)
    gl.generateMipmap(gl.TEXTURE_2D)
    gl.activeTexture(gl.TEXTURE0)
 }
 // A spray of leaves, drawn once. R stores paint variation, alpha the silhouette.
 const leaves=canvas2d(256)
 for(let i=0;i<43;i++){
   const a=i*2.39996,len=35+78*sqrt(rnd()),dx=cos(a),dy=sin(a)
   for(let j=0;j<10;j++){
     const side=j%2===0?1:-1,t=len*(.18+j*.087),b=a+side*(.42+rnd()*.66)
     const x=128+dx*t+cos(b)*8,y=128+dy*t+sin(b)*8
     const val=Math.floor(97+74*rnd()+21*cos(b)-dy*24)
     leaves.fillStyle='rgb('+val+',0,0)'
     leaves.beginPath();leaves.ellipse(x,y,9+rnd()*9,4+rnd()*4,b,0,tau);leaves.fill()
     leaves.strokeStyle='rgba(255,0,0,.32)'
     leaves.lineWidth=1.55;leaves.beginPath();leaves.moveTo(x,y)
     leaves.lineTo(x+cos(b)*10,y+sin(b)*10);leaves.stroke()
   }
 }
 texture(1,leaves)
 const grain=canvas2d(256),pixels=grain.createImageData(256,256)
 for(let i=0;i<pixels.data.length;i+=4){
    pixels.data[i]=rnd()*255;pixels.data[i+1]=rnd()*255;pixels.data[i+2]=rnd()*255;pixels.data[i+3]=255
 }
 grain.putImageData(pixels,0,0);texture(2,grain,true)
 const ao=canvas2d(2048)
 ao.fillStyle='#fff';ao.fillRect(0,0,2048,2048)
 ao.translate(1024,1024);ao.scale(10,10)
 ao.globalCompositeOperation='multiply'
 function contact(x,y,w,d,strength=1,kind=0){
   ao.save();ao.translate(x,y);ao.scale(w,d)
   const g=ao.createRadialGradient(0,0,0,0,0,1)
   g.addColorStop(0,['rgba(0,255,255,','rgba(255,0,255,','rgba(255,255,0,'][kind]+strength+')')
   g.addColorStop(1,'rgba(255,255,255,0)')
   ao.fillStyle=g;ao.fillRect(-1,-1,2,2);ao.restore()
 }
 let vertices=[],attributes=[],indices=[],rig=[],actor=null,bone=0
 const actors=[],obstacles=[],blankets=[]
 function flush(name){
   if(!indices.length)return
   const floats=new Float32Array(vertices),paint=new Uint32Array(floats.buffer)
   for(let i=3;i<paint.length;i+=4)paint[i]=vertices[i]
   upload('Summer.'+name,floats,new Uint32Array(indices),null,new Float32Array(attributes),rig.length?new Uint16Array(rig):null)
   rig=[]
   vertices=[];attributes=[];indices=[]
 }
 function vertex(p,c,n,tag=11){
   vertices.push(p[0],p[1],p[2],(c>>>16)|((c&255)<<16)|(c&65280)|(tag<<24))
   if(actor)rig.push(actor.id+1,bone)
   else if(rig.length)rig.push(0,0)
   attributes.push(n[0],n[1],n[2])
 }
 function spray(p,size,color,angle=rnd()*tau,tag=12){
   const i=vertices.length/4
   for(const [x,y] of [[-1,-1],[1,-1],[1,1],[-1,1]])vertex(p,color,[x*size,y*size,angle],tag)
   indices.push(i,i+1,i+2,i,i+2,i+3)
 }
 function limb(a,b,r,t,c,k=7){
   const axis=unit(sub(b,a))
   const u=unit(cross(axis,Math.abs(axis[2])>.9?[0,1,0]:[0,0,1])),v=cross(axis,u)
   let base=vertices.length/4
   for(let j=0;j<k;j++){
     const normal=plus(u.map(x=>x*cos(tau*j/k)),v,sin(tau*j/k))
     vertex(plus(a,normal,r),c,normal);vertex(plus(b,normal,t),c,normal)
     const f=base+2*j,g=base+2*((j+1)%k)
     indices.push(f,g,g+1,f,g+1,f+1)
     if(j>0&&j<k-1)indices.push(base,g,f,base+1,f+1,g+1)
   }
 }
 // Shared unit ellipsoids, with smooth shading independent of silhouette detail.
 function sphere(k,m){
    const pts=[[0,0,-1]],idx=[]
    for(let j=1;j<m;j++){
      const lat=Math.PI*(j/m-.5)
      for(let i=0;i<k;i++){
        const a=tau*i/k
        pts.push([cos(a)*cos(lat),sin(a)*cos(lat),sin(lat)])
        const f=1+(j-1)*k+i,g=1+(j-1)*k+(i+1)%k
        if(j===1)idx.push(0,g,f)
        if(j===m-1)idx.push(f,g,1+(m-1)*k)
        else idx.push(f,g,g+k,f,g+k,f+k)
      }
    }
    pts.push([0,0,1])
    return {pts,idx}
 }
 const small=sphere(5,3),round=sphere(8,5)
 function oval(p,w,d,h,c,shape=small){
   const off=vertices.length/4
   for(const n of shape.pts)vertex([p[0]+w*n[0],p[1]+d*n[1],p[2]+h*n[2]],c,n)
   for(const i of shape.idx)indices.push(off+i)
 }
 function treeLayer(trunks,crowns){
   const foliage=[]
   // Each trunk occupies 16 vertices plus three 12-vertex forks in the source.
   if(trunks.length!==477*52*4||crowns.length!==477*168*4)throw Error('Unexpected tree data')
   for(let i=0;i<477;i++){
     const [x,y]=center(trunks,i*52,8)
     const bark=pick([0x98623a,0xab7647,0x8c603c,0xb0804e])
     const root=[x,y,.01],fork=[x+(rnd()-.5)*.39,y+(rnd()-.5)*.39,2.35+rnd()*.94]
     const foot=plus(root,sub(fork,root),.26)
     limb(root,foot,.42,.252,bark,9);limb(foot,fork,.256,.194,bark,9)
     oval(fork,.207,.207,.24,bark,round)
     contact(x,y,1.4,1.4,.62);contact(x,y,5,5,.27)
     for(let j=0;j<5;j++){
       const a=j*tau/5+i
       limb([x+.68*cos(a),y+.68*sin(a),.025],foot,.026,.192,bark,6)
     }
     const variety=rnd()*26-13
     for(let j=0;j<4;j++){
       const off=i*168+42*j,c=center(crowns,off,42)
       let sum=0
       for(let q=off*4;q<(off+42)*4;q+=4)
         sum+=Math.hypot(crowns[q]-c[0],crowns[q+1]-c[1],crowns[q+2]-c[2])
       const size=sum/42
       const bend=plus(fork,sub(c,fork),.52)
       bend[0]+=(rnd()-.5)*1.05;bend[1]+=(rnd()-.5)*1.05
       limb(fork,bend,.152,.106,bark);limb(bend,c,.108,.048,bark)
       const branch=plus(fork,sub(bend,fork),.51)
       limb(branch,[bend[0]+.57,bend[1]-.53,bend[2]+.68],.066,.016,bark,5)
       for(let b=0;b<3;b++){
         const a=rnd()*tau
         const tip=[c[0]+size*.78*cos(a),c[1]+size*.78*sin(a),c[2]-.57+rnd()]
         limb(bend,tip,.073,.027,bark,5)
         foliage.push([tip,size*.46,variety])
       }
       foliage.push([c,size*.71,variety])
     }
   }
   flush('Branches')
   for(const [p,size,tint] of foliage){
     const count=size>1.43?21:10
     for(let j=0;j<count;j++){
       const a=2.39996*j+p[0],z=(j+.5)/count*2-1,r=sqrt(1-z*z)
       const n=[cos(a)*r,sin(a)*r,z]
       const offset=size*(.54+rnd()*.28)
       const center=plus(p,n,offset)
       const sun=Math.max(0,-.62*n[0]-.52*n[1]+.59*z)
       const t=Math.min(1,Math.max(0,.22+.53*sun+.19*z+(p[2]-7)*.047+rnd()*.2))
       const col=((47+t*126+tint)<<16)|((92+107*t+tint*.6)<<8)|(47+27*t)
       spray(center,size*(.53+rnd()*.32),col)
     }
   }
   flush('Foliage')
 }
 function garden(v,faces){
   // Distribute planting only on the upper faces of mapped beds.
   for(let i=0;i<faces.length;i+=3){
     const a=center(v,faces[i],1),b=center(v,faces[i+1],1),c=center(v,faces[i+2],1)
     if([a,b,c].some(p=>Math.abs(p[2]-.34)>.005))continue
     const area=Math.abs(cross(sub(b,a),sub(c,a))[2])*.5
     for(let j=0,n=Math.floor(area*1.35+rnd());j<n;j++){
       let u=rnd(),w=rnd()
       if(u+w>1){u=1-u;w=1-w}
       const p=plus(plus(a,sub(b,a),u),sub(c,a),w)
       p[2]+=.19+rnd()*.17
       const r=.28+rnd()*.42
       spray(p,r,pick([0x5c852e,0x477242,0x6a9945,0x96ac33,0x326940]),rnd()*tau,13)
       if(rnd()<.44){
         const color=pick([0xff927b,0xffc240,0xffeed0,0xd191cb,0xf16e59])
         for(let m=0;m<4;m++)spray([p[0]+rnd()*.4-.2,p[1]+rnd()*.4-.2,p[2]+r*.48+rnd()*.24],.066+rnd()*.092,color,rnd()*tau,14)
       }
     }
   }
   flush('Beds')
 }
 const skins=[0xeeb184,0xce8960,0x995838,0xf7c195,0x985138,0xc37b51,0xe7a174]
 const hair=[0x483025,0x65371d,0x342827,0x30212a,0x9e5326,0xd39242,0x54403a]
 const shirts=[0xf8e0b4,0xe47849,0x367781,0x418c91,0x5772a1,0xebb442,0xef9071,0xffedcf,0x4c7458,0xc95338]
 function head(f,y,z,skin,hairColor,hat){
    oval(f(0,y,z),.148,.15,.182,skin,round)
    oval(f(0,y-.036,z+.078),.162,.165,.135,hairColor,round)
    if(rnd()<.26)oval(f(0,y-.158,z+.106),.093,.092,.104,hairColor)
    for(const side of [-1,1]){
       oval(f(side*.139,y,z-.011),.03,.029,.04,skin)
       oval(f(side*.059,y+.136,z-.008),.013,.013,.018,0x41282a)
    }
    if(hat){
       const c=pick([0xf7cd82,0xd69b52,0xfce6ae])
       oval(f(0,y,z+.142),.245,.245,.026,c,round)
       oval(f(0,y,z+.189),.158,.158,.081,c,round)
       oval(f(0,y,z+.165),.164,.164,.014,0xad6631,round)
    }
 }
 function visitors(v,lawn=false){
    // The v01 hip, left ankle and two shoes encode the original stance and yaw.
    if(v.length%(4*138))throw Error('Unexpected character data')
    for(let i=0;i<v.length/4;i+=138){
       const [x,y,hip]=center(v,i,7)
       const shoe=center(v,i+58,8),seated=hip-shoe[2]<.71
       const right=center(v,i+88,5)
       let dx=(right[0]-x)/.096,dy=(right[1]-y)/.096
       const m=Math.hypot(dx,dy);dx/=m;dy/=m
       const z=shoe[2]-.06
       const f=(s,t,h)=>[s,t,h]
       const carrying=Math.abs(x-49.32)<.02&&Math.abs(y+5)<.02
       const walk=carrying||!seated&&.07<Math.abs((shoe[1]-y)*dx-(shoe[0]-x)*dy-.045)
       const skin=pick(skins),pants=pick([0x334351,0x43445b,0x9b7656,0x465972,0x544250])
       const shirt=pick(shirts),top=(seated?1.01:1.34)+rnd()*.078,waist=hip-z
       const lean=carrying?.128:seated?.054:.032,skirt=!seated&&!carrying&&rnd()<.21
       const shorts=!seated&&!skirt&&rnd()<.38,bag=!seated&&!carrying&&rnd()<.42
       const jacket=rnd()<.37,shoeColor=pick([pants,0x463833,0xffecd2])
       const id=actors.length,sip=seated&&i%5===0
       const elbow=carrying?.164:seated?.103:0
       actor={id,x:id===111?x-.88:x,y,z,angle:Math.atan2(dy,dx),top,lean,waist,elbow,sip,walk,lawn,carrying,seed:3827+id}
       actors.push(actor);bone=0
       if(!walk)contact(actor.x,y,.54,.54,.63,1)
       oval(f(0,0,waist),.186,.14,.123,skirt?shirt:pants)
       limb(f(0,0,waist),f(0,lean,top-.08),.169,.192,shirt,9)
       oval(f(0,lean,top-.08),.194,.166,.112,shirt,round)
       limb(f(0,lean,top-.055),f(0,lean,top+.132),.073,.079,skin)
       if(skirt)limb(f(0,0,waist-.33),f(0,0,waist+.075),.247,.151,shirt,10)
       if(bag){
          oval(f(0,-.176,waist+.252),.164,.119,.213,0x925730,round)
          oval(f(0,-.244,waist+.189),.13,.076,.09,0xc08246)
          for(const j of [-1,1])limb(f(.121*j,-.16,waist+.3),f(.121*j,.142,top-.154),.032,.027,0x84512f)
       }
       bone=1;head(f,lean+.014,top+.154,skin,pick(hair),!carrying&&rnd()<.22)
       for(const j of [-1,1]){
          const foot=seated?.427:0,leg=j<0?2:5,arm=j<0?8:10
          const knee=f(j*.103,seated?.372:0,seated?.475:(waist+.084)/2)
          const ankle=f(j*.114,foot,.084)
          const shoe=f(j*.114,foot+.057,.069)
          if(!walk)contact(actor.x+shoe[0]*dx-shoe[1]*dy,y+shoe[0]*dy+shoe[1]*dx,.215,.215,.84,1)
          bone=leg
          limb(f(j*.085,0,waist),knee,.098,.082,skirt?skin:pants)
          bone=leg+1;limb(knee,ankle,.079,.053,shorts||skirt?skin:pants)
          oval(knee,.081,.082,.084,skirt?skin:pants)
          bone=leg+2;limb(f(j*.114,foot-.018,.077),f(j*.114,foot+.124,.069),.073,.073,shoeColor)
          oval(f(j*.114,foot+.135,.069),.073,.068,.06,shoeColor)
          const shoulder=f(j*.154,lean,top-.067)
          const elbow=f(j*.218,carrying?.164:seated?.103:-foot*.67,top-.318)
          const sipping=sip&&j===1
          const hand=f(j*(carrying?.196:.188),carrying?.35:seated?.342:.046-foot,carrying?.935:seated?(sipping?.923:.719):waist+.01+rnd()*.09)
          bone=arm+1;if(sipping)limb(plus(hand,[0,0,-.064]),plus(hand,[0,0,.084]),.057,.068,0xffefd1)
          bone=arm;limb(shoulder,elbow,.081,.067,shirt);oval(shoulder,.082,.076,.081,shirt)
          bone=arm+1;limb(elbow,hand,.065,.045,jacket?shirt:skin)
          oval(elbow,.067,.069,.068,shirt)
          oval(hand,.059,.058,.072,skin)
          if(j===1&&!seated&&!carrying&&!bag&&rnd()<.25){
             limb(hand,plus(hand,[0,0,-.13]),.017,.019,0x684839)
             limb(plus(hand,[0,0,-.35]),plus(hand,[0,0,-.119]),.127,.116,0xddac6b,5)
          }
       }
    }
 }
 function picnic(v){
   // v01 starts with 15 two-person blankets, each followed by a picnic basket.
   for(let i=0;i<v.length/4-40;i++){
     if(Math.abs(v[i*4+2]-.10)>.006||Math.abs(v[i*4+38]-.10)>.006||
        Math.abs(v[i*4+42]-.39)>.006||Math.abs(v[i*4+78]-.39)>.006)continue
     const [x,y]=center(v,i,20)
     blankets.push([x,y,.51]);i+=39
   }
   if(blankets.length!==15)throw Error('Unexpected basket layout')
   let count=0
   for(let i=0;i<v.length/4-140;i++){
     const p=center(v,i,8),q=center(v,i+8,8)
     if(Math.abs(p[2]-.259)>.001&&Math.abs(p[2]-.226)>.001)continue
     if(Math.abs(q[2]-p[2]-.467)>.002&&Math.abs(q[2]-p[2]-.005)>.002)continue
     const h=center(v,i+16,42),lying=q[2]-p[2]<.2
     if(Math.abs(h[2]-p[2]-(lying?.041:.685))>.005)continue
     const side=unit([q[1]-p[1],p[0]-q[0],0]),hairColor=pick(hair)
     oval(plus(h,[0,0,1],.084),.155,.151,.136,hairColor,round)
     if(rnd()<.3)oval(plus(plus(h,side,.063),[0,0,.188]),.086,.085,.086,hairColor)
     for(const s of [-1,1]){
        const elbow=plus(p,side,.27*s)
        elbow[2]+=lying?-.045:.205
        const hand=plus(plus(p,side,.164*s),[side[1],-side[0],0],.286)
        hand[2]+=lying?-.054:.245
        limb(elbow,hand,.059,.045,0xd79869)
        oval(hand,.055,.063,.047,0xe7ac7b)
     }
     obstacles.push([p[0],p[1],1.64])
     contact(p[0],p[1],.78,.76,.53,1)
     count++;i+=180
   }
   return count
 }
 // World-space pools and luminous glass share the same anchors. Channels are
 // switched on in sequence: café tables, path lanterns, then the festoons.
 function evening(lamps,shades){
   const pools=canvas2d(1024),lights=[]
   pools.fillStyle='#000';pools.fillRect(0,0,1024,1024)
   pools.translate(512,512);pools.scale(5,5);pools.globalCompositeOperation='lighter'
   function pool(x,y,r,channel,power){
     const color=['255,0,0','0,255,0','0,0,255'][channel]
     const g=pools.createRadialGradient(x,y,0,x,y,r)
     for(const [at,m] of [[0,1],[.28,.73],[.6,.26],[1,0]])g.addColorStop(at,'rgba('+color+','+m*power+')')
     pools.fillStyle=g;pools.fillRect(x-r,y-r,2*r,2*r)
   }
   function glow(p,r,group){lights.push([p,r,group])}
   for(let i=0;i<4;i++){
     for(const n of [60,104]){
       const p=center(lamps,136*i+n,16)
       glow(p,.26,1);pool(p[0],p[1],11,1,.64)
     }
   }
   for(let i=0;i<10;i++){
     const p=center(lamps,544+66*i+24,42)
     glow(p,.225,1);pool(p[0],p[1],12,1,1)
   }
   function strand(x,y,u,v,z){
     const n=Math.ceil(Math.hypot(x-u,y-v)/1.26)
     let a=[x,y,z]
     for(let i=1;i<=n;i++){
       const f=i/n,b=[x+(u-x)*f,y+(v-y)*f,z-.52*sin(Math.PI*f)]
       limb(a,b,.014,.014,0x534539,4)
       if(i<n){
         glow(plus(b,[0,0,-.055]),.068,2)
         pool(b[0],b[1],5.8,2,.17)
       }
       a=b
     }
   }
   for(let i=0;i<8;i++){
     const a=lights[8+i][0],b=lights[10+i][0]
     strand(a[0],a[1],b[0],b[1],3.39)
   }
   for(let i=0;i<shades.length/4;i+=72){
     const [x,y]=center(shades,i,12)
     glow([x,y,2.85],.125,0)
     pool(x,y,6.1,0,.91)
   }
   for(const y of [-21,-15,-8,7,13,19]){
     pool(47.1,y,5,0,.85)
     glow([47.1,y,1.02],.068,0)
   }
   pool(-49,.61,12,0,.94)
   for(const point of blankets){
     const [x,y]=point
     pool(x,y,3.9,2,.66)
     glow(point,.086,3)
   }
   flush('Festoon')
   for(const [p,r,group] of lights)spray(p,r,0xffe6a4,group,15)
   flush('Lights')
   for(const [p,r,group] of lights)spray(p,r*9,0xffb456,group,16)
   flush('Glow')
   texture(5,pools)
 }
 function build(pieces){
    const get=k=>pieces.get(k).v
    treeLayer(get('Trunks'),get('Summer.Crowns'))
    garden(get('Planting'),pieces.get('Planting').indices)
    const chairs=get('Seats')
    for(let i=0;i<chairs.length/4;i+=96){
      const [x,y]=center(chairs,i+48,32)
      contact(x,y,.57,.57,.56,2)
    }
    visitors(get('Visitors'));visitors(get('Summer.People'),true)
    actor=null
    const resting=picnic(get('Summer.Picnic'))
    flush('Guests')
    for(const a of actors)if(a.walk){
      actor=a;bone=0
      const i=vertices.length/4
      for(const [x,y] of [[-1,-1],[1,-1],[1,1],[-1,1]])vertex([x*.51,y*.63,.012],0x13102a,[x,y,a.z],17)
      indices.push(i,i+1,i+2,i,i+2,i+3)
    }
    actor=null;flush('Footprints')
    // Bind a copy of the original chair to the carrier's independent joint.
    const original=pieces.get('Carried'),chair=original.v.slice(),owner=actors.find(a=>a.carrying)
    const chairRig=new Uint16Array(chair.length/2),c=cos(owner.angle),s=sin(owner.angle)
    for(let i=0;i<chair.length;i+=4){
      const x=chair[i]-owner.x,y=chair[i+1]-owner.y
      chair[i]=x*c+y*s;chair[i+1]=y*c-x*s;chair[i+2]-=owner.z
      chairRig[i/2]=owner.id+1;chairRig[i/2+1]=12
    }
    upload('Summer.Chair',chair,original.indices,null,null,chairRig)
    texture(3,ao)
    parkLife.routes(actors,obstacles)
    const data=new Float32Array(actors.length*parkLife.stride*4)
    gl.activeTexture(gl.TEXTURE4)
    gl.bindTexture(gl.TEXTURE_2D,gl.createTexture())
    gl.texStorage2D(gl.TEXTURE_2D,1,gl.RGBA32F,parkLife.stride,actors.length)
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.NEAREST)
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.NEAREST)
    gl.activeTexture(gl.TEXTURE0)
   if(resting!==61)throw Error('Unexpected picnic pose data')
    evening(get('Lighting'),get('Summer.Shade'))
    return t=>{
      for(const a of actors)parkLife.pose(data,a,t)
      gl.activeTexture(gl.TEXTURE4)
      gl.texSubImage2D(gl.TEXTURE_2D,0,0,0,parkLife.stride,actors.length,gl.RGBA,gl.FLOAT,data)
      gl.activeTexture(gl.TEXTURE0)
      return data
    }
 }
 return build
}
