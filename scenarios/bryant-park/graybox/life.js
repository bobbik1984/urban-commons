'use strict'
// Time of day is a lighting track. Body motion always uses elapsed seconds.
const parkLife=(()=>{
 const {sin,cos,PI,hypot,atan2}=Math
 const start=15*60,end=21*60+30,seconds=720
 const clamp=x=>Math.max(0,Math.min(1,x))
 function smooth(x){x=clamp(x);return x*x*(3-2*x)}
 function clock(){
   return {minute:start,elapsed:0,playing:true,speed:1,
     seek(value){if(Number.isFinite(value))this.minute=Math.min(end,Math.max(start,value))},
     advance(dt){
       if(!this.playing||!Number.isFinite(dt)||dt<=0)return
       this.elapsed+=dt
       this.seek(this.minute+dt*(end-start)*this.speed/seconds)
     }}
 }
 function sky(minute){
   const t=(minute-start)/(end-start)
   const dusk=smooth((minute-1090)/136),night=smooth((minute-1190)/90)
   return {azimuth:211-55*t,altitude:42-34*smooth((minute-900)/328),
     gold:smooth((minute-970)/200)*(1-smooth((minute-1175)/67)),
     sun:1-smooth((minute-1150)/84),dusk,night,
     lights:smooth((minute-1135)/115)}
 }
 // Rounded lanes, paired walkers and gaps. Arc length sets the foot cadence.
 function circuit(x0,y0,x1,y1,r){
   const w=x1-x0-2*r,h=y1-y0-2*r,q=PI*r/2,length=2*(w+h)+4*q
   const corners=[[x0+r,y0+r,w],[x1-r,y0+r,h],[x1-r,y1-r,w],[x0+r,y1-r,h]]
   return (seconds,phase,speed,dir,z)=>{
     const s=seconds*speed
     let d=((s*dir/length+phase)%1+1)%1*length
     for(let i=0;i<4;i++){
       const [x,y,len]=corners[i],a=i*PI/2
       const turn=Math.min(d,q)/r+a-PI/2,line=Math.max(0,d-q)
       if(d<=len+q||i===3)return [x+r*sin(turn)+line*cos(a),y-r*cos(turn)+line*sin(a),turn-dir*PI/2,z,s,1]
       d-=len+q
     }
   }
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
   const inner=circuit(-42.25,-26.36,49.98,28.48,4.3)
   const outer=circuit(-43.11,-27.14,50.92,29.25,5.1)
   const plaza=circuit(-69,-12,-59.2,13,3.8),terrace=circuit(55.9,-3.5,68.9,2.12,2.25)
   for(const a of actors)if(a.lawn&&!a.walk)obstacles.push([a.x,a.y,.86])
   let lane=0,grass=0
   const occupied=[]
   for(const a of actors){
     if(!a.walk||a.carrying)continue
     const i=a.id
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
     }else if(i<174){
       const j=lane++,out=j%2,phase=(Math.floor(j/2)+.4*sin(1.63*j))/31
       a.route=t=>(out?outer:inner)(t,phase,out?1.29:1.07,out?-1:1,.025)
     }else if(i<200){
       const j=i-174
       a.route=t=>plaza(t,(j+.22*sin(j*3))/26,.91,1,.02)
     }else{
       const j=i-200
       a.route=t=>terrace(t,(j+.17*sin(j*2))/22,.78,-1,.82)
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
 const stride=39
 function pose(data,a,t){
   const i=a.id,phase=i*2.39996
   const story=a.carrying?chairStory(a,t):null
   const [x,y,yaw,z,dist,speed]=story?[story.x,story.y,story.yaw,a.z,story.dist,story.speed]:
     a.route?a.route(t):[a.x,a.y,a.angle,a.z,0,0]
   const c=cos(yaw),s=sin(yaw),step=.53+.09*sin(phase)
   const cycle=dist/(step*2)+phase
   const gait=.029*speed*cos(4*PI*(cycle-.25))-.03*speed
   const bob=story?gait-story.drop*(1-story.release)-.326*story.sit:gait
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
   if(story){
     const k=(i*stride+36)*4
     const u=cos(a.angle),v=sin(a.angle)
     data.set([u,-v,0,story.cx,v,u,0,story.cy,0,0,1,a.z+gait*(1-story.release)-story.drop],k)
   }
   joint(0,0,0,0,bob+breath)
   joint(1,.075*sin(t*1.34+phase)+.04*talk,a.lean,a.top+.055,bob+breath,0,tilt)
   for(let j=0;j<2;j++){
     const f=(cycle+j*.5)%1
     // During stance the foot moves back at ground speed. The swing knee leads.
     const swing=2*f-1
     const foot=(story?.sit||0)*.384+step*speed*(f<.5?.5-2*f:smooth(swing)-.5)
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
     const gest=(a.carrying?0:talk*(1-speed))*(j===1?.26:.073)
     const shoulder=story?story.release*(swingArm-.34):swingArm+gest,arm=8+2*j
     const height=a.top-.067,reach=a.elbow-a.lean
     joint(arm,shoulder,a.lean,height,bob+breath)
     const dy=reach*(cos(shoulder)-1)+.251*sin(shoulder)
     const dz=reach*sin(shoulder)+.251*(1-cos(shoulder))
     const sip=a.sip&&j===1?smooth((sin(.55*t+phase)-.56)*3.5):0
     joint(arm+1,shoulder+(story?0:.14*speed)+gest*.88+sip*.39,a.elbow,a.top-.318,bob+breath+dz,dy)
   }
 }
 return {clock,sky,start,end,routes,pose,stride,circuit,stroll,chairStory}
})()
if(typeof module!=='undefined')module.exports=parkLife
