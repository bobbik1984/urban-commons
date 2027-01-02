'use strict'
const test=require('node:test')
const assert=require('node:assert/strict')
const sun=require('./solar.js'),lunch=require('./lunch.js'),life=require('./life.js')
const near=(a,b,tolerance=.00001)=>assert.ok(Math.abs(a-b)<tolerance,a+' vs '+b)
const day=sun.summer
test('New York summer and winter, transition days and malformed input',()=>{
  assert.equal(day.offset,-4)
  assert.equal(sun.day('2026-12-21').offset,-5)
  assert.equal(sun.day('2026-03-08').offset,-4)
  assert.equal(sun.day('2026-11-01').offset,-5)
  assert.throws(()=>sun.day('2026-02-29'),RangeError)
  assert.throws(()=>day.position(NaN),RangeError)
  near(sun.day('2026-12-21').position(720).altitude,25.81,.25)
})
test('NOAA fractional-year reference, 3.68 m lamp and true north rotation',()=>{
  near(sun.north,119.114,.001)
  for(const [minute,az,alt,len,x,y] of [[720,140.744,68.912,1.419,16.67,31.94],
      [900,245.412,59.077,2.204,19.30,33.20],[1080,279.754,25.625,7.672,25.21,33.97]]){
    const light=life.sky(minute),k=Math.PI/180
    near(light.azimuth,az,.3);near(light.altitude,alt,.15)
    const length=3.68/Math.tan(light.altitude*k)
    near(length,len,.04)
    near(18-length*Math.cos(light.yaw*k),x,.02)
    near(31.42-length*Math.sin(light.yaw*k),y,.02)
  }
  assert.ok(life.sky(1200).sun>0)
  assert.equal(life.sky(1230).sun,0)
})
test('canopy projection is down-sun and rejects objects behind the ray',()=>{
  const shade=sun.shade([[0,0,5.45,1]],{altitude:45,yaw:0})
  assert.equal(shade(-5,0),1)
  assert.equal(shade(5,0),0)
  assert.equal(sun.shade([[0,0,1,1]],life.sky(1290))(0,0),0)
})
const seats=[-45,-40,-35,-25,-20,-5,0,5,10,15,20,25,30,40,50]
 .map(x=>({id:157+x/5,x,y:38.5,angle:Math.PI+.05}))
const none=()=>()=>0
test('shade changes the target and blocked chairs force reselection or departure',()=>{
  const schedule=[[720,15,1,32]]
  const choose=(blocked,shade=none)=>lunch.plan(seats,day,shade,new Set(blocked),schedule).visits
  assert.equal(choose([])[0].seat,160)
  assert.notEqual(choose([160])[0].seat,160)
  assert.equal(choose(seats.map(c=>c.id)).length,0)
  assert.equal(choose([],()=>x=>x===20?3:0)[0].seat,161)
  assert.equal(lunch.plan(seats,sun.day('2026-06-21'),none).visits.length,0)
  assert.equal(lunch.plan(seats.slice(0,1),day,none,undefined,[[720,-45,2,30]]).visits.length,0)
})
test('weekday lunch, free seats, simultaneous reservations and reuse after leaving',()=>{
  const plan=lunch.plan(seats,day,none)
  assert.deepEqual(lunch.counts(plan,675),{empty:15,occupied:0})
  assert.ok(lunch.counts(plan,745).occupied>5)
  assert.equal(lunch.counts(plan,900).empty,15)
  assert.ok(plan.visits.some(v=>v.count===1)&&plan.visits.some(v=>v.count===3))
  assert.ok(plan.chairs.some(c=>c.history.length>1))
  for(const c of plan.chairs){
    for(const [i,v] of c.history.entries()){
      if(i){
        assert.ok(v.pick>=c.history[i-1].leave+1.6)
        assert.deepEqual(v.from,c.history[i-1].to)
      }
      const after=lunch.chairAt(c,v.leave+1)
      near(after.x,v.to.x);near(after.y,v.to.y);near(after.lift,0)
      const before=lunch.chairAt(c,v.pick)
      near(before.x,v.from.x);near(before.y,v.from.y)
    }
    near(lunch.chairAt(c,675).x,c.x)
  }
})
test('arrival, carrying, sitting, departure and seeks keep finite, continuous transforms',()=>{
  const plan=lunch.plan(seats,day,none)
  for(const v of plan.visits){
    assert.equal(lunch.pose(v,675),undefined)
    assert.equal(lunch.pose(v,900),undefined)
    assert.equal(lunch.pose(v,v.pick+2).carry,1)
    const p=lunch.pose(v,v.sit)
    near(p.sit,1);near(p.x,v.to.x);near(p.y,v.to.y)
    const actor={id:0,lunch:v,z:.016,waist:.9,lean:.032,elbow:.07,top:1.38}
    const data=new Float32Array(life.stride*4)
    let prev
    for(let m=v.pick-45;m<v.leave+45;m+=.05){
      const q=lunch.pose(v,m)
      life.pose(data,actor,m,m)
      assert.ok(data.every(Number.isFinite))
      if(q&&prev)assert.ok(Math.hypot(q.x-prev.x,q.y-prev.y)<.22)
      prev=q
    }
  }
})
test('evening shifts with date, overnight sunlight is off, weekends leave seats untouched',()=>{
  const august=sun.day('2026-08-30')
  assert.ok(august.duskShift<0)
  assert.ok(life.sky(1190,august).lights>life.sky(1190).lights)
  assert.equal(life.sky(1220,august).sun,0)
  const plan=lunch.plan(seats,august,none)
  assert.equal(lunch.counts(plan,745).empty,seats.length)
  assert.ok(plan.chairs.every(c=>lunch.chairAt(c,745)===c))
})

const fs=require('node:fs'),path=require('node:path'),zlib=require('node:zlib')
function asset(name){
  const file=fs.readFileSync(path.join(__dirname,name),'utf8')
  return JSON.parse(file.slice(file.indexOf('{'),file.lastIndexOf('}')+1))
}
const skip=!fs.existsSync(path.join(__dirname,'park.js'))&&'Requires the local park.js'
test('v04 canopy, clearances and repeated use of the same north chair',{skip},()=>{
  const meshes=asset('park.js').meshes
  const read=name=>{
    const [,n,,encoded]=meshes.find(m=>m[0]===name)
    const raw=zlib.inflateSync(Buffer.from(encoded,'base64'))
    return new Float32Array(raw.buffer,raw.byteOffset,n*4)
  }
  const crowns=[],v=read('Summer.Crowns')
  for(let i=0;i<v.length;i+=42*4){
    const p=[0,0,0]
    for(let j=i;j<i+42*4;j+=4)for(let k=0;k<3;k++)p[k]+=v[j+k]/42
    let radius=0
    for(let j=i;j<i+42*4;j+=4)radius+=Math.hypot(v[j]-p[0],v[j+1]-p[1],v[j+2]-p[2])/42
    crowns.push([...p,radius*.78])
  }
  const shade=light=>sun.shade(crowns,light)
  const plan=lunch.plan(seats,day,shade)
  assert.equal(plan.visits.length,19)
  const chair=plan.chairs.find(c=>c.id===160)
  assert.deepEqual(chair.history.map(v=>v.sit),[725,778])
  const moved=lunch.chairAt(chair,900)
  near(moved.x,16.5);near(moved.y,39.42)
  assert.equal(shade(day.position(932))(moved.x,moved.y),0)
  assert.ok(shade(day.position(933))(moved.x,moved.y)>0)
  const alt=lunch.plan(seats,day,shade,new Set([chair.id]))
  assert.ok(alt.visits.some(v=>v.pick===718))
  assert.ok(!alt.visits.some(v=>v.seat===chair.id))
  for(let tick=675*20;tick<890*20;tick++){
    const m=tick/20,positions=plan.visits.map(v=>lunch.pose(v,m))
    const far=(a,b)=>Math.hypot(a.x-b.x,a.y-b.y)>=.45
    positions.forEach((p,i)=>{
      if(!p)return
      for(let j=0;j<i;j++)if(positions[j])assert.ok(far(p,positions[j]),'crowding at '+m)
      for(const c of plan.chairs)if(c.id!==plan.visits[i].seat)
        assert.ok(far(p,lunch.chairAt(c,m)),'seat conflict at '+m)
    })
  }
})

test('playback cache requires sustained slow frames and sustained recovery',()=>{
  const cache=require('./playback.js')()
  for(const dt of [0,-1,52,75,64,55,40,90,90,90,90])cache.sample(dt)
  assert.equal(cache.enabled,false)
  cache.sample(60)
  assert.equal(cache.enabled,true)
  for(let i=0;i<150;i++)cache.sample(16)
  assert.equal(cache.enabled,true)
  cache.sample(16)
  assert.equal(cache.enabled,false)
})

test('lunch rig keeps both elbows connected and brings the spoon from bowl to lips',()=>{
  const visits=lunch.plan(seats,day,none).visits
  const data=new Float32Array(life.stride*4*visits.length)
  for(const v of visits){
    const a={id:v.id,lunch:v,z:.016,waist:.9,lean:.032,elbow:.07,top:1.38}
    const point=(bone,x,y,z)=>[0,4,8].map(j=>{
      const k=a.id*life.stride*4+bone*12+j
      return data[k]*x+data[k+1]*y+data[k+2]*z+data[k+3]
    })
    const distance=(p,q)=>Math.hypot(...p.map((n,i)=>n-q[i]))
    let dipped=false,raised=false
    for(let frame=0;frame<300;frame++){
      const t=frame/30
      life.pose(data,a,t,v.sit+2+t*life.rate)
      for(const side of [-1,1]){
        const elbow=[side*.218,a.elbow,a.top-.318],arm=side<0?8:10
        near(distance(point(arm,...elbow),point(arm+1,...elbow)),0)
      }
      const spoon=point(13,-.002,.421,a.top-.316)
      const mouth=point(1,0,.178,a.top+.082)
      const bowl=point(9,-.055,.36,a.top-.272)
      if(distance(spoon,bowl)<.09&&spoon[2]<bowl[2])dipped=true
      const gap=distance(spoon,mouth)
      assert.ok(gap>.02,'spoon crosses face')
      if(gap<.045)raised=true
    }
    assert.ok(dipped&&raised)
    const seat= {history:[v]}
    for(let i=0;i<=100;i++){
      const m=v.pick+i/20,c=lunch.chairAt(seat,m)
      life.pose(data,a,i/10,m)
      const grip=point(11,.121,.336,a.top-.392)
      const rail=[c.x+.121*Math.cos(c.angle)+.244*Math.sin(c.angle),
                  c.y+.121*Math.sin(c.angle)-.244*Math.cos(c.angle),.84+c.lift]
      assert.ok(distance(grip,rail)<.005,'grip detached during lift or turn')
    }
  }
})
