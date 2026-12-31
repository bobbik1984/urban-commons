'use strict'
const assert=require('node:assert/strict')
const life=require('./life.js')
const a=life.clock(),b=life.clock()
b.speed=12
a.advance(32);b.advance(32)
assert.equal(a.elapsed,b.elapsed)
assert.ok(Math.abs(b.minute-a.minute-11*32*390/720)<1e-9)
b.playing=false;b.advance(400)
assert.equal(b.elapsed,32)
b.seek(NaN);b.advance(-1)
assert.ok(Number.isFinite(b.minute))
b.seek(-99);assert.equal(b.minute,life.start)
b.playing=true;b.advance(60)
assert.equal(b.minute,life.end)
b.advance(1)
assert.equal(b.elapsed,93)
assert.equal(life.sky(b.minute).sun,0)
assert.equal(life.sky(b.minute).lights,1)
let prev=life.sky(life.start)
for(let minute=life.start;minute<=life.end;minute++){
  const next=life.sky(minute)
  assert.ok(next.altitude<=prev.altitude&&next.lights>=prev.lights)
  for(const key in next)assert.ok(Number.isFinite(next[key])&&Math.abs(prev[key]-next[key])<.3)
  prev=next
}
const loop=life.circuit(-43,-27,51,29,5)
const stroll=life.stroll([0,0],[15,-2],1,6,.7,.07)
for(const route of [stroll,t=>loop(t,.32,1.29,-1,.02),t=>loop(t,.71,1.07,1,.02)]){
  const data=new Float32Array(life.stride*4)
  let [x,y,heading]=route(0)
  const actor={id:0,lean:.032,waist:.84,elbow:0,top:1.4,route}
  for(let frame=1;frame<30*310;frame++){
    const t=frame/30,[u,v,theta]=route(t)
    assert.ok(Math.hypot(u-x,v-y)<.044)
    assert.ok(Math.cos(theta-heading)>.99)
    life.pose(data,actor,t)
    assert.ok(data.every(Number.isFinite))
    assert.ok(Math.abs(data[3]-u)<.00001)
    x=u;y=v;heading=theta
  }
}
const obstacle=[[3,1,1.6]]
const walkers=Array.from({length:12},(_,i)=>({id:222+i,lawn:true,walk:true,x:i,y:2,seed:1400+i}))
assert.equal(life.routes(walkers,obstacle),12)
for(let n=0;n<1200;n++){
  for(const walker of walkers){
    const [x,y]=walker.route(n/10)
    assert.ok(Math.hypot(x-3,y-1)>1.599)
  }
}
assert.throws(()=>life.routes([{lawn:true,walk:true,x:0,y:0,seed:1}],[[0,0,100]]),/No clear grass walk/)
const carrier={id:0,angle:1.42,x:49.32,y:-5,z:.03,waist:.84,elbow:.164,top:1.39,lean:.128,carrying:true}
const mats=new Float32Array(life.stride*4)
const seated=life.chairStory(carrier,17)
assert.equal(seated.sit,1)
assert.deepEqual(life.chairStory(carrier,600),seated)
for(let frame=0;frame<20*30;frame++){
  const t=frame/30
  life.pose(mats,carrier,t)
  assert.ok(mats.every(Number.isFinite))
  if(t>=10){
    const story=life.chairStory(carrier,t)
    assert.equal(story.cx,seated.cx)
    assert.equal(story.cy,seated.cy)
    assert.ok(Math.abs(mats[155]-(carrier.z-.126))<1e-6)
  }
}
console.log('Daylight, pause, gait, turns, chair and path clearance passed.')
