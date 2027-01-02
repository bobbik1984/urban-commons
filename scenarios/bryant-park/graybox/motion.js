'use strict'
// Ground coordinates in metres. Simulation seconds are independent of the
// calendar and of the speed selected for the sun and the lunch schedule.
const parkMotion=(()=>{
 const {sin,cos,atan2,hypot,min,max,PI}=Math
 const clamp=(v,a,b)=>min(b,max(a,v))
 const step=1/30
 function generator(seed){
   return ()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)
 }
 // Paths between tables and lawn edge, with two ways round the fountain.
 // The raised terrace is a separate connected component until stairs have gait.
 function network(terrace){
   const nodes=[],edges=[]
   function node(x,y,look=null){
     const n={x,y,look,id:nodes.length}
     nodes.push(n)
     return n
   }
   function link(a,b,w){
     edges.push({a,b,w,length:hypot(a.x-b.x,a.y-b.y)})
   }
   function chain(path,w){
     for(let i=1;i<path.length;i++)link(path[i-1],path[i],w)
   }
   if(terrace){
     const south=[],north=[]
     for(const x of [55.6,60,64.8,69.9]){
       const a=node(x,-2.8),b=node(x,2.35)
       south.push(a);north.push(b)
       chain([node(x,-13.5,-PI/2),a,b,node(x,12.6,PI/2)],.61)
     }
     chain(south,.9);chain(north,.93)
     link(south[0],north[1],.68);link(south[2],north[3],.68)
   }else{
     const sw=node(-42.93,-26.9),nw=node(-42.93,28.78)
     const se=node(50.98,-26.9),ne=node(50.98,28.78)
     const stops=[-28,-10,9,28,44]
     chain([sw,...stops.map(x=>node(x,-26.9,0)),se],.58)
     chain([nw,...stops.map(x=>node(x,28.78,PI)),ne],.57)
     chain([se,node(50.98,-13,-PI/2),node(50.98,9,-PI/2),ne],.61)
     const s=node(-42.93,-8.6),n=node(-42.93,9.3)
     chain([sw,node(-42.93,-19,-PI/2),s,node(-42.93,.6,PI/2),n,node(-42.93,19,-PI/2),nw],.58)
     const l=node(-57.2,-8.6),r=node(-57.2,9.3),mid=node(-57.2,.48,-PI/2)
     chain([s,node(-49,-8.6,0),l],1.65)
     chain([n,node(-49,9.3,PI),r],1.65)
     chain([l,mid,r],1.36)
     const west=node(-69,0,-PI/2)
     chain([l,node(-68,-9.3,-PI/2),west,node(-68,10,-PI/2),r],1.65)
     link(west,mid,2.3);link(west,l,1.3);link(west,r,1.3)
   }
   // All-pairs shortest paths. No graph search in the frame loop.
   const next=nodes.map(()=>[]),cost=nodes.map(a=>nodes.map(b=>a===b?0:Infinity))
   for(const e of edges)for(const [a,b] of [[e.a,e.b],[e.b,e.a]]){
     next[a.id][b.id]={edge:e,to:b}
     cost[a.id][b.id]=e.length
   }
   for(const k of nodes)for(const i of nodes)for(const j of nodes){
     const d=cost[i.id][k.id]+cost[k.id][j.id]
     if(d<cost[i.id][j.id]){
       cost[i.id][j.id]=d
       next[i.id][j.id]=next[i.id][k.id]
     }
   }
   return {edges,nodes,next,stops:nodes.filter(n=>n.look!==null)}
 }
 function person(x,y,pace,yaw){
   return {x,y,yaw,pace,vx:pace*cos(yaw),vy:pace*sin(yaw),hold:0,dist:0,visits:0}
 }
 function walkers(ids,terrace=false){
   const random=generator(terrace?804:819),people=[]
   const {edges,next,stops}=network(terrace)
   const length=edges.reduce((s,e)=>s+e.length,0)
   function plan(a,from){
     let goal
     do goal=stops[Math.floor(random()*stops.length)]
     while(goal===from||goal===a.last)
     a.goal=goal;a.last=from
     a.prev=a.edge;Object.assign(a,next[from.id][goal.id])
   }
   for(const id of ids){
     let a
     for(let attempt=0;attempt<500;attempt++){
       let t=length*random()
       const edge=edges.find(e=>(t-=e.length)<0)
       const f=random(),{a:u,b:v}=edge
       const side=.88*edge.w*sin(7.721*id+attempt)
       const x=u.x+(v.x-u.x)*f+(v.y-u.y)*side/edge.length
       const y=u.y+(v.y-u.y)*f-(v.x-u.x)*side/edge.length
       if(people.some(p=>(p.x-x)**2+(p.y-y)**2<1.18))continue
       const to=random()<.5?u:v
       a=person(x,y,.77+.81*random(),atan2(to.y-y,to.x-x))
       a.id=id;a.bias=.22+.59*random()
       a.wait=2+random()**2*23
       a.edge=edge;a.to=to;a.goal=to;a.last=null
       people.push(a)
       break
     }
     if(!a)throw Error('Overcrowded walk network')
   }
   function aim(a){
     if(a.hold>0){
       a.look=a.to.look
       if((a.hold-=step)<=0)plan(a,a.to)
       return
     }
     const {to,goal,edge}=a,dx=to.x-a.x,dy=to.y-a.y,d=hypot(dx,dy)
     const stop=to===goal&&to.look!==null
     if(d<(stop?.89:.96)){
       if(to!==goal){a.prev=edge;Object.assign(a,next[to.id][goal.id])}
       else if(stop){a.hold=a.wait*(.58+.76*random());a.visits++}
       else plan(a,to)
       return
     }
     const other=edge.a===to?edge.b:edge.a
     const ux=(to.x-other.x)/edge.length,uy=(to.y-other.y)/edge.length
     const side=dy*ux-dx*uy
     // Across the plaza people can fan out, then converge for a turn.
     const spread=max(0,edge.w-.62)*clamp((d-1)/4,0,1)
     const offset=min(.62,edge.w*a.bias)+spread*(.85*sin(a.id*14.57)+.13*sin(a.dist*.49))
     const correction=clamp(1.45*(offset-side),-.83,.83)
     const pace=a.pace*clamp((dx*ux+dy*uy)*1.65,-1,1)
     a.ax=pace*ux+correction*uy;a.ay=pace*uy-correction*ux
   }
   // Project onto the current walkable strip, allowing a turn in the
   // overlapping part of a junction. Lateral passing cannot reach a table.
   function project(a,edge){
     const {a:u,b:v,w,length}=edge
     const f=clamp(((a.x-u.x)*(v.x-u.x)+(a.y-u.y)*(v.y-u.y))/(length*length),0,1)
     const dx=a.x-u.x-f*(v.x-u.x),dy=a.y-u.y-f*(v.y-u.y)
     const d=hypot(dx,dy)
     if(d<=w)return 0
     a.cx=a.x-dx*(1-w/d);a.cy=a.y-dy*(1-w/d)
     return d-w
   }
   function constrain(a){
     const e=project(a,a.edge)
     if(!e){a.prev=null;return}
     const x=a.cx,y=a.cy
     if(a.prev){
       const d=project(a,a.prev)
       if(!d)return
       if(d<e){a.x=a.cx;a.y=a.cy;return}
     }
     a.x=x;a.y=y
   }
   return simulate(people,aim,constrain,false)
 }
 const count=140
 function rink(){
   const random=generator(202708),people=[]
   // Each leg ends somewhere across the next sector, or at a rail. Learners
   // favour the outside. A few visitors practise short glides in the middle.
   function target(a){
     const {x,y}=a
     a.rail=!a.practice&&random()<(a.pace<1.35?.39:.105)
     if(a.practice){
       a.tx=4+(random()-.5)*19;a.ty=(random()-.5)*12
     }else{
       const angle=atan2(y/15,(x-4)/24)+.68+.97*random()
       const u=cos(angle),v=sin(angle),maxR=1/max(Math.abs(u),Math.abs(v))
       const r=maxR*(a.rail?1:a.pace<1.35?.77+.17*random():.34+.61*random())
       a.tx=4+23.3*r*u;a.ty=14.8*r*v
     }
     a.timeout=5+1.8*hypot(a.tx-x,a.ty-y)/a.pace
   }
   for(let i=0;i<count;i++){
     let x,y
     do{x=4+(random()-.5)*46.4;y=(random()-.5)*29.4}
     while(people.some(a=>(x-a.x)**2+(y-a.y)**2<1.67))
     const a=person(x,y,.79+random()*2.26,atan2((x-4)/24,-y/15))
     a.practice=i%9===0;a.offset=2*PI*random()
     if(a.practice)a.pace*=.65
     people.push(a)
     target(a)
     if((Math.abs(x-4)>22||Math.abs(y)>14)&&random()<.78){
       a.hold=4+12*random();a.vx=a.vy=0
     }
   }
   function aim(a){
     if(a.hold>0){
       a.look=atan2(-a.y,4-a.x)
       if((a.hold-=step)<=0)target(a)
       return
     }
     const dx=a.tx-a.x,dy=a.ty-a.y,d=hypot(dx,dy)
     if(d<(a.rail?.8:2.2)||(a.timeout-=step)<0){
       if(a.rail&&d<.8){a.hold=3+random()*14;a.visits++}
       else target(a)
       return
     }
     const stroke=a.offset+a.dist*2.3
     const speed=a.pace*(.94+.14*sin(stroke*2))*(a.rail?min(1,d*.47):1)
     const slide=.21*cos(stroke)*min(1,d/2)
     a.ax=speed*(dx-slide*dy)/d;a.ay=speed*(dy+slide*dx)/d
   }
   function constrain(a){
     a.x=clamp(a.x,-19.42,27.42);a.y=clamp(a.y,-14.85,14.85)
   }
   return simulate(people,aim,constrain,true)
 }
 // Fixed ticks with interpolated output. Anticipate the nearest approach of
 // two moving centres, brake for slower traffic and pass on the right.
 function simulate(people,aim,constrain,ice){
   let remainder=0
   const grid=new Map(),pairs=[],minGap=ice?1.03:.68
   function tick(){
     grid.clear();pairs.length=0
     for(const a of people){
       a.px=a.x;a.py=a.y;a.previousYaw=a.yaw;a.previousDist=a.dist
       a.ax=a.ay=0;a.look=null
       aim(a)
       const key=Math.floor(a.x/4)+128*Math.floor(a.y/4)
       for(let j=-128;j<=128;j+=128)for(let k=-1;k<=1;k++){
         const bucket=grid.get(key+j+k)
         if(!bucket)continue
         for(const b of bucket){
           const dx=a.x-b.x,dy=a.y-b.y,d2=dx*dx+dy*dy
           if(d2>16)continue
           if(d2<4)pairs.push(a,b)
           const vx=a.vx-b.vx,vy=a.vy-b.vy
           const t=clamp(-(dx*vx+dy*vy)/(.01+vx*vx+vy*vy),0,ice?1.25:.97)
           let x=dx+vx*t,y=dy+vy*t
           const gap=minGap+(ice?.68:.38),d=hypot(x,y)
           if(d>=gap)continue
           const f=(gap-d)*(ice?1.44:1.7)/(1+t)
           // Break exact head-on symmetry with a small right-hand bias.
           if(d<.38&&t>0){x+=vy*.15;y-=vx*.15}
           const l=max(.05,hypot(x,y))
           x*=f/l;y*=f/l
           if(a.hold<=0){a.ax+=x;a.ay+=y}
           if(b.hold<=0){b.ax-=x;b.ay-=y}
         }
       }
       if(!grid.has(key))grid.set(key,[])
       grid.get(key).push(a)
     }
     for(const a of people){
       const f=min(1,a.pace*1.14/max(.01,hypot(a.ax,a.ay)))
       const dx=a.ax*f-a.vx,dy=a.ay*f-a.vy
       const r=min(step*(ice?2.25:5.8),step*(ice?2.35:3.2)/max(.01,hypot(dx,dy)))
       a.vx+=dx*r;a.vy+=dy*r
       a.x+=a.vx*step;a.y+=a.vy*step
       constrain(a)
     }
     for(let pass=0;pass<3;pass++)for(let j=0;j<pairs.length;j+=2){
       const a=pairs[j],b=pairs[j+1],x=a.x-b.x,y=a.y-b.y
       const d=Math.sqrt(x*x+y*y)
       if(d>=minGap||!d)continue
       const f=(minGap-d)/d
       a.x+=x*f*.5;a.y+=y*f*.5;b.x-=x*f*.5;b.y-=y*f*.5
       constrain(a);constrain(b)
     }
     for(const a of people){
       const dx=a.x-a.px,dy=a.y-a.py,d=hypot(dx,dy)
       a.dist+=d
       const look=a.look??(d>.003?atan2(dy,dx):a.yaw)
       const diff=look-a.yaw,limit=step*(ice?1.65:3.1)
       a.yaw+=clamp(atan2(sin(diff),cos(diff)),-limit,limit)
       a.speed+=.23*(min(1,d/(step*(ice?1.85:.66)))-a.speed)
     }
   }
   for(const a of people){a.speed=0;a.sample=[]}
   // Stagger departures, so the first frame already includes resting visitors.
   for(let i=0;i<120;i++)tick()
   function advance(seconds){
     if(!Number.isFinite(seconds)||seconds<0)throw RangeError('Invalid motion duration')
     remainder+=min(seconds,.25)
     while(remainder>=step){tick();remainder-=step}
     const f=remainder/step
     for(const a of people){
       const p=a.sample
       p[0]=a.px+f*(a.x-a.px);p[1]=a.py+f*(a.y-a.py)
       p[2]=a.previousYaw+f*(a.yaw-a.previousYaw)-PI/2
       p[3]=ice?.17:a.x>54.5?.82:.02
       p[4]=a.previousDist+f*(a.dist-a.previousDist);p[5]=a.speed
     }
   }
   advance(0)
   return {people,advance}
 }
 // Convert the source pose to hip-local coordinates once. Keep the original
 // positions in xyz for the static Winter Peak capacity study.
 function localSkaters(vertices){
   if(vertices.length!==count*138*4)throw Error('Unexpected winter skater mesh')
   const out=new Float32Array(count*138*3)
   for(let i=0;i<count;i++){
     function mean(start,n,c){
       let sum=0
       for(let j=start;j<start+n;j++)sum+=vertices[(i*138+j)*4+c]
       return sum/n
     }
     const x=mean(0,7,0),y=mean(0,7,1)
     const yaw=atan2(mean(88,5,1)-y,mean(88,5,0)-x)
     const c=cos(yaw),s=sin(yaw)
     for(let j=0;j<138;j++){
       const k=i*138+j,dx=vertices[k*4]-x,dy=vertices[k*4+1]-y
       out[3*k]=c*dx+s*dy;out[3*k+1]=c*dy-s*dx;out[3*k+2]=i
     }
   }
   return out
 }
 return {walkers,rink,localSkaters,count}
})()
if(typeof module!=='undefined')module.exports=parkMotion
