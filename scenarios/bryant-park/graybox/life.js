'use strict'
// Shared local time for sunlight and lunch. Ambient movement uses elapsed seconds.
const parkLife=(()=>{
 const {sin,cos,PI,hypot,atan2}=Math
 const lunch=typeof module==='undefined'?parkLunch:require('./lunch.js')
 const solar=typeof module==='undefined'?parkSun:require('./solar.js')
 const start=11*60+15,end=21*60+30,rate=390/720
 const clamp=x=>Math.max(0,Math.min(1,x))
 function smooth(x){x=clamp(x);return x*x*(3-2*x)}
 function clock(){
   return {minute:start,elapsed:0,playing:true,speed:1,end,
     seek(value){if(Number.isFinite(value))this.minute=Math.min(this.end,Math.max(start,value))},
     advance(dt){
       if(!this.playing||!Number.isFinite(dt)||dt<=0)return
       this.elapsed+=dt
       this.seek(this.minute+dt*rate*this.speed)
     }}
 }
 function sky(minute,day=solar.summer){
   const light=day.position(minute)
   minute-=day.duskShift
   const dusk=smooth((minute-1090)/136),night=smooth((minute-1190)/90)
   return {...light,
     gold:smooth((minute-970)/200)*(1-smooth((minute-1175)/67)),
     sun:smooth(light.altitude/12),dusk,night,
     lights:smooth((minute-1135)/115)}
 }
 // A walk between two resting points, with an eased stop and a look around.
 function stroll(from,to,pace,hold,phase,z){
   const [x,y]=from,dx=to[0]-x,dy=to[1]-y,len=hypot(dx,dy),heading=atan2(-dx,dy)
   const ramp=.65,travel=len/pace+ramp,half=travel+hold
   return t=>{
     const u=(t+phase*half*2)%(2*half),v=u%half
     const rest=Math.max(0,v-travel),back=u>=half
     const speed=clamp(Math.min(v,travel-v)/ramp)
     const dist=v<ramp?v*v*pace/(2*ramp):v>travel-ramp?len-.5*pace*ramp*speed*speed:pace*(v-ramp/2)
     const f=back?1-dist/len:dist/len
     const look=.38*smooth(rest/1.8)*(1-smooth((rest-hold+2)/1.5))
     const turn=PI*smooth((rest-hold+1.55)/1.42)+look
     return [x+dx*f,y+dy*f,heading+(back?PI:0)+turn,z,dist+(back?len:0),speed]
   }
 }
 function routes(actors,obstacles){
   for(const a of actors)if(a.lawn&&!a.walk)obstacles.push([a.x,a.y,.86])
   let grass=0
   const occupied=[]
   for(const a of actors){
     if(!a.walk||a.carrying)continue
     if(a.lawn){
       // Keep a clear corridor past blankets, reclining readers and conversation groups.
       // Reserve each walk, including its endpoints, before placing the next visitor.
       const rnd=()=>{a.seed=Math.imul(a.seed,1664525)+1013904223|0;return (a.seed>>>0)/4294967296}
       let best=null,score=-Infinity
       for(let attempt=0;attempt<240;attempt++){
         const x=attempt<80?a.x:82*rnd()-40,y=attempt<80?a.y:48*rnd()-23
         const angle=rnd()*2*PI,len=6+22*rnd(),dx=len*cos(angle),dy=len*sin(angle)
         if(Math.max(Math.abs(x+dx-1),Math.abs(x-1))>41||Math.max(Math.abs(y+dy-.6),Math.abs(y-.6))>24.6)continue
         const clear=([px,py,r])=>{
           const f=clamp(((px-x)*dx+(py-y)*dy)/(len*len))
           return (px-x-f*dx)**2+(py-y-f*dy)**2>r*r
         }
         if(!obstacles.every(clear)||!occupied.every(clear))continue
         const rank=len+(attempt<80?9:0)
         if(rank>score){score=rank;best=[x,y,dx,dy,len]}
       }
       if(!best)throw Error('No clear grass walk')
       const [x,y,dx,dy,len]=best
       for(let m=0;m<len+.49;m+=.49)occupied.push([x+dx*m/len,y+dy*m/len,.88])
       a.route=stroll([x,y],[x+dx,y+dy],.72+.49*rnd(),6+19*rnd(),rnd(),.07)
       grass++
     }
   }
   return grass
 }
 // A chair is carried facing the lawn. After setting it down the visitor
 // goes around the seat, backs up and settles. This happens once per viewing.
 function chairStory(a,t){
   const ease=(at,dt)=>smooth((t-at)/dt)
   const move=ease(2.6,5.2),lower=ease(8,1.2),release=ease(9.2,.78)
   const side=ease(10,1.35)-ease(12.45,1.42)
   const forward=ease(11,1.78),sit=ease(14.5,1.6)
   const stride=2.81*move,around=.77*side
   const advance=stride+.926*forward-.384*sit
   const c=cos(a.angle),s=sin(a.angle)
   const yaw=a.angle-1.32*ease(9.72,.74)+1.32*ease(10.85,.7)+1.35*ease(12.16,.69)-1.35*ease(13.43,.7)
   const speed=Math.min(1,3.7*move*(1-move)+3.5*side*(1-side)+3.6*forward*(1-forward))
   return {x:a.x-s*advance+c*around,y:a.y+c*advance+s*around,yaw,dist:stride+1.49*(ease(10,1.35)+ease(12.45,1.42))*.5+.926*forward,
     speed,drop:.126*lower,release,sit,cx:a.x-s*stride,cy:a.y+c*stride}
 }
 // One row per visitor. Each joint is three RGBA texels (affine transform).
 const stride=42
 // Two-link reach in the visitor's sagittal plane. Distances match the
 // upper arm and forearm in summer.js. Target the top rail behind the seat.
 function gripAngles(a,shoulderZ,lift){
   const reach=a.elbow-a.lean
   const upper=hypot(reach,.251),lower=hypot(.336-a.elbow,.074)
   const forward=.55-.244-a.lean,down=shoulderZ-(.84+lift)
   const d=hypot(forward,down)
   const angle=(x,y)=>Math.acos(Math.max(-1,Math.min(1,(d*d+x*x-y*y)/(2*d*x))))
   const axis=atan2(forward,down)
   return [axis-angle(upper,lower)-atan2(reach,.251),axis+angle(lower,upper)-atan2(.336-a.elbow,.074)]
 }
 function pose(data,a,t,minute){
   const i=a.id,phase=i*2.39996
   const meal=a.lunch&&lunch.pose(a.lunch,minute)
   if((a.office||a.lunch)&&!meal){
     const start=i*stride*4
     data.fill(0,start,start+stride*4)
     for(let k=start+11;k<start+stride*4;k+=12)data[k]=-3000
     return
   }
   const story=meal||(a.carrying?chairStory(a,t):null)
   const [x,y,yaw,z,dist,speed]=story?[story.x,story.y,story.yaw,a.z-(meal ? .4*smooth((meal.y-69)/1.4):0),story.dist,story.speed]:
     a.route?a.route(t):[a.x,a.y,a.angle,a.z,0,0]
   const c=cos(yaw),s=sin(yaw),step=.53+.09*sin(phase)
   const cycle=dist/(step*2)+phase
   const gait=.029*speed*cos(4*PI*(cycle-.25))-.03*speed
   const grip=meal ? smooth(1+(minute-a.lunch.pick)/.35)*smooth(1+(a.lunch.pick+5-minute)/.32) : 0
   const bob=meal?gait-.35*meal.sit-.115*grip*(1-meal.carry):story?gait-story.drop*(1-story.release)-.326*story.sit:gait
   const breath=.009*sin(1.94*t+phase)
   // Rotation around a local X pivot, followed by a local head turn.
   function joint(bone,angle=0,py=0,pz=0,lift=bob,shift=0,turn=0){
     const k=(i*stride+bone*3)*4,m=cos(angle),n=sin(angle)
     const u=cos(yaw+turn),v=sin(yaw+turn)
     const yy=py+shift,zz=pz+lift
     data[k]=u;data[k+1]=-v*m;data[k+2]=v*n;data[k+3]=x-s*yy+v*(m*py-n*pz)
     data[k+4]=v;data[k+5]=u*m;data[k+6]=-u*n;data[k+7]=y+c*yy-u*(m*py-n*pz)
     data[k+8]=0;data[k+9]=n;data[k+10]=m;data[k+11]=z+zz-n*py-m*pz
   }
   const talk=smooth((sin(t*(.39+.09*cos(phase))+phase)-.21)*1.55)
   const tilt=(.16+.32*talk)*sin(.82*t+phase)*(1-.68*speed)
   if(a.carrying){
     const k=(i*stride+36)*4
     const u=cos(a.angle),v=sin(a.angle)
     data.set([u,-v,0,story.cx,v,u,0,story.cy,0,0,1,a.z+gait*(1-story.release)-story.drop],k)
   }
   // Keep the pelvis in contact. Breathing still drives the head and arms.
   joint(0,0,0,0,bob+breath*(1-(meal?.sit??0)))
   // Stagger scoops, lift, a short pause at the lips and a slower return.
   // Fade the gesture before standing, even if the clock is being scrubbed.
   let bite=0,scoop=0,listen=0
   if(meal?.eating){
     const cycle=t*(.16+.021*sin(phase))+i*.381966+.045*sin(t*.71+phase)
     const u=cycle-Math.floor(cycle)
     const active=smooth((minute-a.lunch.sit)/.6)*smooth((a.lunch.leave-minute)/.7)
     bite=active*(smooth((u-.12)/.16)-smooth((u-.35)/.21))
     scoop=active*(smooth(u/.06)-smooth((u-.06)/.06))
     if(a.lunch.count>1)listen=active*(smooth((u-.56)/.14)-smooth((u-.86)/.14))
   }
   const look=meal ? -.18*meal.sit+.14*bite+.21*listen+.034*sin(t*2.1+phase)
     : .075*sin(t*1.34+phase)+.04*talk
   const glance=meal ? (.10*sin(t*.82+phase)+.29*listen*sin(phase+t*.38))*(1-bite) : tilt
   joint(1,look,a.lean,a.top+.055,bob+breath,0,glance)
   for(let j=0;j<2;j++){
     const f=(cycle+j*.5)%1
     // During stance the foot moves back at ground speed. The swing knee leads.
     const swing=2*f-1
     const stance=meal?.sit ? .383+(j?1:-1)*(.034+.029*sin(phase)) : .384
     const foot=(story?.sit||0)*stance+step*(1-.74*grip)*speed*(f<.5?.5-2*f:smooth(swing)-.5)
     const lift=.132*speed*sin(PI*clamp(swing))
     const leg=2+j*3
     if(a.route||story){
       const height=a.waist-.084+bob-lift
       const bend=Math.acos(Math.min(1,hypot(foot,height)/(a.waist-.084)))
       const thigh=atan2(foot,height)+bend,shin=thigh-2*bend
       const length=(a.waist-.084)/2
       joint(leg,thigh,0,a.waist)
       joint(leg+1,shin,0,a.waist-length,bob+length*(1-cos(thigh)),length*sin(thigh))
       joint(leg+2,-.18*sin(2*PI*clamp(swing))*speed,0,.084,lift,foot)
     }else joint(leg),joint(leg+1),joint(leg+2)
     const swingArm=-.37*speed*cos(2*PI*f)
     const gest=(a.carrying||meal?0:talk*(1-speed))*(j===1?.26:.073)
     const arm=8+2*j
     let shoulder=meal ? .09+.06*meal.sit+(j===1?0:.28)*grip
        +(j===1?-.11*meal.sit+.46*bite-.045*scoop+.045*listen:0)
       : story ? story.release*(swingArm-.34) : swingArm+gest
     const height=a.top-.067,reach=a.elbow-a.lean
     const hold=j===1&&grip ? gripAngles(a,z+height+bob+breath,meal.carry*.13) : null
     if(hold)shoulder+=grip*(hold[0]-shoulder)
     joint(arm,shoulder,a.lean,height,bob+breath)
     const dy=reach*(cos(shoulder)-1)+.251*sin(shoulder)
     const dz=reach*sin(shoulder)+.251*(1-cos(shoulder))
     const sip=a.sip&&j===1?smooth((sin(.55*t+phase)-.56)*3.5):0
     // Rotate at the actual elbow. The spoon stays in the dish during transport.
     const wrist=meal&&j===1 ? .24*meal.sit+.76*bite-.042*scoop+.08*listen : 0
     const forearm=hold ? shoulder+grip*(hold[1]-hold[0]) : shoulder+wrist+(story?0:.14*speed)+gest*.88+sip*.39
     joint(arm+1,forearm,a.elbow,a.top-.318,bob+breath+dz,dy)
     if(meal&&j===0){
       // Bowl contents follow the left forearm until the meal is finished.
       joint(12,shoulder,a.elbow,a.top-.318,bob+breath+dz-(minute>=a.lunch.leave?3000:0),dy)
       joint(13,shoulder,a.elbow,a.top-.318,bob+breath+dz+.09,dy-.037)
     }else if(meal){
       const k=(i*stride+13*3)*4,hand=(i*stride+11*3)*4
       const take=smooth(meal.sit)
       for(let j=0;j<12;j++)data[k+j]+=take*(data[hand+j]-data[k+j])
     }
   }
 }
 return {clock,sky,start,end,rate,routes,pose,stride,stroll,chairStory}
})()
if(typeof module!=='undefined')module.exports=parkLife
