'use strict'
// Local preview schedule, not measured demand. Each wave has an arrival minute,
// preferred part of the north promenade, party size and meal duration.
const parkLunch=(()=>{
 const {hypot,sin,cos,atan2,PI}=Math
 const waves=[[706,-40,2,39],[712,4,1,34],[718,15,3,35],[723,-23,2,39],
   [729,29,2,32],[738,-4,1,33],[757,6,1,25],[769,15,2,31],
   [780,-39,2,29],[788,28,2,24],[802,15,1,23]]
 const ease=x=>x<=0?0:x>=1?1:x*x*(3-2*x)
 const turn=(a,b,t)=>a+atan2(sin(b-a),cos(b-a))*t
 const dist=(a,b)=>hypot(a.x-b.x,a.y-b.y)
 // Replay from immutable anchors so seeking backwards restores every chair.
 function plan(seats,day,shadeAt,blocked=new Set(),schedule=waves){
   const chairs=seats.map(s=>({...s,history:[]})),visits=[]
   if(!day.workday)return {chairs,visits}
   const current=chairs.map(c=>({...c,until:0}))
   for(const [minute,area,count,duration] of schedule){
     const shade=shadeAt(day.position(minute+4))
     const free=current.filter(c=>!blocked.has(c.id)&&c.until<=minute&&Math.abs(c.x-area)<13)
     let best
     // Score a complete circle before reserving any of its chairs.
     for(const shift of [0,-1.5,1.5,-3,3,-5,5]){
       const x=area+shift,y=38.4
       const candidates=free.slice(),moves=[]
       let score=-Math.abs(shift)*.65
       for(let i=0;i<count;i++){
         const a=PI/2+i*2*PI/count,r=count===1?0:1.02
         const to={x:x+r*cos(a),y:y+r*sin(a),angle:count===1?PI+.2:a+PI/2}
         candidates.sort((a,b)=>dist(a,to)-dist(b,to))
         const chair=candidates.shift()
         if(!chair||dist(chair,to)>8)break
         const shadeHits=shade(to.x,to.y)
         score+=Math.min(3,shadeHits)*1.6-dist(chair,to)*.22
         moves.push({chair,to,shadeHits})
       }
       if(moves.length!==count||moves.some(m=>current.some(c=>!moves.some(v=>v.chair===c)&&dist(c,m.to)<1.44)))continue
       if(!best||score>best.score)best={moves,score}
     }
     if(!best)continue
     const initial=current.map(({id,x,y})=>({id,x,y}))
     for(const [i,{chair,to,shadeHits}] of best.moves.entries()){
       const from={x:chair.x,y:chair.y,angle:chair.angle}
       const waitForGroup=i===0&&from.y>39&&best.moves.some(m=>Math.abs(m.chair.x-from.x)>.6)
       // Allow time for a detour to the far side of a previously turned seat.
       const detour=i>0&&cos(from.angle)>.9 ? .6 : 0
       const pick=minute+(waitForGroup?2:i*.85+detour),sit=pick+7,leave=sit+duration
       // Split incoming and outgoing traffic at the two garden gates.
       // Leave the centre clear when walking back past the other chairs.
       const gate=area<0?-22.95:13.05,back=gate+1.86
       const lane=39.77,entrance=-17.3+i*.55
       const approach=initial.some(c=>c.id!==chair.id&&Math.abs(c.x-from.x)<.62&&c.y>from.y)?1:0
       const path=[[entrance,74],[entrance,51.35+i*.57],[gate+.56*i,51.35+i*.57],
         [gate+.56*i,lane],[from.x+approach,lane],[from.x+approach,from.y+.87],[from.x,from.y+.55]]
       // Reused chairs may face a different way. Finish behind the backrest.
       const delta=turn(PI,from.angle,1)-PI
       const segments=Math.ceil(Math.abs(delta)/.55)
       for(let k=1;k<=segments;k++){
         const a=PI+delta*k/segments
         path.push([from.x+.55*sin(a),from.y-.55*cos(a)])
       }
       const side=count===2&&i===1?1:0
       const exit=[[to.x,to.y+.55],[to.x+side,to.y+.85],[to.x+side,40.23],
         [back,40.23],[back,53.58],[-14.7,53.58],[-14.7,74]]
       const visit={id:visits.length,seat:chair.id,from,to,pick,sit,leave,shadeHits,count,path,exit}
       visits.push(visit);chair.history.push(visit)
       Object.assign(chair,to,{until:leave+1.6})
     }
   }
   avoidCrossings(chairs,visits)
   return {chairs,visits}
 }
 function chairAt(chair,m){
   let state=chair
   for(const v of chair.history){
     if(m<v.pick)break
     const {from,to}=v,t=ease((m-v.pick-.55)/3.9)
     const lift=.13*(ease((m-v.pick)/.55)-ease((m-v.pick-4.45)/.55))
     state={x:from.x+(to.x-from.x)*t,y:from.y+(to.y-from.y)*t,
       angle:turn(from.angle,to.angle,ease((m-v.pick-3.8)/1.2)),lift}
   }
   return state
 }
 function walk(path,distance){
   let d=distance
   for(let i=1;i<path.length;i++){
     const [x,y]=path[i-1],dx=path[i][0]-x,dy=path[i][1]-y,len=hypot(dx,dy)
     if(len<.001)continue
     if(d<=len){
       let yaw=atan2(-dx,dy)
       if(i+1<path.length){
         const next=path[i+1]
         yaw=turn(yaw,atan2(path[i][0]-next[0],next[1]-path[i][1]),ease((d-len+.8)/.8))
       }
       return {x:x+dx*d/len,y:y+dy*d/len,yaw,dist:distance,speed:1,sit:0,carry:0}
     }
     d-=len
   }
 }
 function length(path){return path.slice(1).reduce((s,[x,y],i)=>s+hypot(x-path[i][0],y-path[i][1]),0)}
 function motion(v,m){
   const {pick,sit,leave,to,from}=v
   if(m<pick){
     const d=length(v.path)+(m-pick)*2.3
     if(d<0)return
     const p=walk(v.path,d)
     if(p)p.yaw=turn(p.yaw,from.angle,ease(1+(m-pick)/.38))
     return p
   }
   if(m>leave+2)return walk(v.exit,(m-leave-2)*2.3)
   const chair=chairAt({history:[v]},m)
   const around=ease((m-pick-5)/1.2)
   const rise=ease((m-leave)/.8),settle=ease((m-sit+.8)/.8)-rise
   const departure=ease((m-leave-.8)/1.2)
   // Keep the grip in chair space through the turn. Walk around the outside
   // of the seat after release; stand up towards the original exit lane.
   const yaw=turn(chair.angle,PI,departure)
   const side=sin(PI*around)*.59
   const forward=-.55+1.11*around-.56*settle
   const out=turn(to.angle,0,departure)
   const x=chair.x+(departure ? -.56*sin(out) : cos(yaw)*side-sin(yaw)*forward)
   const y=chair.y+(departure ? (.56-.01*departure)*cos(out) : sin(yaw)*side+cos(yaw)*forward)
   const progress=ease((m-pick-.55)/3.9)
   return {x,y,yaw,sit:settle,dist:dist(from,to)*progress+1.7*(around+departure),
     speed:Math.min(1,4*(progress*(1-progress)+around*(1-around)+departure*(1-departure))),
     eating:m>=sit&&m<leave,carry:chair.lift/.13}
 }
 // Precompute small lateral steps on walks only. Solving once in local
 // time makes seating and scrub playback independent of the frame rate.
 const steps=10
 function avoidCrossings(chairs,visits){
   if(!visits.length)return
   for(const v of visits)v.offsets=new Map()
   const start=Math.floor(Math.min(...visits.map(v=>v.pick-length(v.path)/2.3))*steps)
   const end=Math.ceil(Math.max(...visits.map(v=>v.leave+2+length(v.exit)/2.3))*steps)
   for(let k=start;k<=end;k++){
     const m=k/steps,people=[]
     for(const v of visits){
       const p=motion(v,m)
       if(!p)continue
       const movable=ease(Math.max(v.pick-m,m-v.leave-2))
       people.push({v,p,x:p.x,y:p.y,movable})
     }
     if(!people.some(a=>a.movable))continue
     const nearby=people.some(a=>a.movable&&a.y<41)?chairs.map(c=>chairAt(c,m)):[]
     for(let n=0;n<3;n++){
       for(const a of people){
         if(!a.movable)continue
         function clear(b,r,share){
           const dx=a.x-b.x,dy=a.y-b.y,d=hypot(dx,dy)
           if(d>=r)return
           const push=(r-d)*a.movable*share
           a.x+=d>.001?dx*push/d:push
           a.y+=d>.001?dy*push/d:0
         }
         if(a.y<41)for(const c of nearby){
           if(a.y>c.y&&a.y>=39.5&&Math.abs(a.x-c.x)<1.5)
             a.y=Math.max(a.y,c.y+.59*ease((1.5-Math.abs(a.x-c.x))/1.04))
           clear(c,.6,1)
         }
         for(const b of people)if(b!==a){
           const dx=Math.abs(a.x-b.x),dy=a.y-b.y
           if(dx<1.65&&Math.abs(dy)<.62&&a.y>39.45&&a.y<40.42){
             const side=dy===0?(a.v.id>b.v.id?1:-1):Math.sign(dy)
             a.y+=(.62-Math.abs(dy))*side*ease((1.65-dx)/1.3)*a.movable*(b.movable?.55:1)
           }
           clear(b,.62,b.movable?.62:1)
         }
       }
     }
     for(const {v,p,x,y} of people)if(x!==p.x||y!==p.y)v.offsets.set(k,[x-p.x,y-p.y])
   }
   // Ease into a sidestep before contact, without moving the pickup anchors.
   for(const v of visits){
     const smooth=new Map()
     for(const [k,[dx,dy]] of v.offsets)for(let j=-3;j<=3;j++){
       const t=(k+j)/steps
       if(t>=v.pick&&t<=v.leave+2)continue
       const weight=(4-Math.abs(j))/16
       const [x,y]=smooth.get(k+j)||[0,0]
       smooth.set(k+j,[x+dx*weight,y+dy*weight])
     }
     v.offsets=smooth
   }
 }
 function pose(v,m){
   const p=motion(v,m)
   if(!p||!v.offsets?.size)return p
   const k=Math.floor(m*steps),f=m*steps-k
   for(let i=0;i<=1;i++){
     const delta=v.offsets.get(k+i)
     if(delta){p.x+=delta[0]*(i?f:1-f);p.y+=delta[1]*(i?f:1-f)}
   }
   return p
 }
 function counts(plan,m){
   const occupied=plan.visits.filter(v=>m>=v.sit&&m<v.leave).length
   return {occupied,empty:plan.chairs.length-occupied}
 }
 return {plan,pose,chairAt,counts}
})()
if(typeof module!=='undefined')module.exports=parkLunch
