'use strict'
const test=require('node:test'),assert=require('node:assert/strict')
const fs=require('node:fs'),path=require('node:path')
const motion=require('./motion.js')
const ids=n=>Array.from({length:n},(_,i)=>i+(n===22?200:112))
const distance=(a,b)=>Math.hypot(a.x-b.x,a.y-b.y)
test('fixed simulation time is independent of frame rate and pause',()=>{
 const a=motion.walkers(ids(22),true),b=motion.walkers(ids(22),true)
 const pause=a.people.map(p=>p.sample.slice())
 a.advance(0)
 assert.deepEqual(a.people.map(p=>p.sample),pause)
 for(let i=0;i<900;i++)a.advance(1/60)
 for(let i=0;i<450;i++)b.advance(1/30)
 a.people.forEach((p,i)=>assert.ok(distance(p,b.people[i])<1e-6))
 for(const dt of [-1,NaN,Infinity])assert.throws(()=>a.advance(dt),RangeError)
})
test('walking trips change destination, pause, avoid the fountain and respect terrace height',()=>{
 for(const terrace of [false,true]){
   const s=motion.walkers(ids(terrace?22:88),terrace)
   let waiting=0,turns=0
   const goals=new Set()
   for(let i=0;i<600;i++){
     s.advance(.2)
     for(const [j,a] of s.people.entries()){
       goals.add(a.goal)
       if(a.hold>0)waiting++
       if(a.prev)turns++
       assert.ok(a.sample.every(Number.isFinite))
       assert.equal(a.sample[3],terrace?.82:.02)
       assert.ok(Math.hypot(a.x+49.14,a.y-.61)>5.5)
       assert.ok(terrace?a.x>54.5:a.x<52)
       assert.ok(Math.hypot(a.x-a.px,a.y-a.py)<.1)
       for(let k=0;k<j;k++){
         const b=s.people[k]
         assert.ok((a.x-b.x)**2+(a.y-b.y)**2>.54**2)
       }
     }
   }
   assert.ok(goals.size>=8&&waiting>500&&turns>0)
   assert.ok(s.people.every(a=>a.dist>35))
   assert.ok(s.people.some(a=>a.visits>=2))
 }
})
test('skaters change speed and direction, rest at the rail and stay inside rounded boards',()=>{
 const {people,advance}=motion.rink()
 assert.equal(people.length,140)
 let stopped=0,fast=0,resumed=0
 const rested=new Set(),crossed=new Set()
 for(let i=0;i<600;i++){
   advance(.2)
   for(const [j,a] of people.entries()){
     const dx=Math.abs(a.x-4),dy=Math.abs(a.y)
     const edge=3-Math.hypot(Math.max(0,dx-21.8),Math.max(0,dy-13))
     assert.ok(edge>.76)
     if(a.hold>0&&a.speed<.05){stopped++;rested.add(j)}
     if(rested.has(j)&&a.speed>.5)resumed++
     if(a.speed>.97)fast++
     if(dx<3&&dy<3)crossed.add(j)
     assert.ok(Math.abs(a.yaw-a.previousYaw)<.056)
     for(let k=0;k<j;k++){
       const b=people[k]
       assert.ok((a.x-b.x)**2+(a.y-b.y)**2>.96**2)
     }
   }
 }
 assert.ok(stopped>500&&fast>500&&resumed>100)
 assert.ok(crossed.size>=4)
})
test('unexpected skater geometry fails early',()=>{
 assert.throws(()=>motion.localSkaters(new Float32Array(138*4)),/skater mesh/)
})
const park=path.join(__dirname,'park.js')
test('source skater hips are centred individually without modifying the original vertices',
 {skip:!fs.existsSync(park)},()=>{
 const text=fs.readFileSync(park,'utf8')
 const meshes=JSON.parse(text.slice(text.indexOf('{'),text.lastIndexOf('}')+1)).meshes
 const [,n,,b64]=meshes.find(m=>m[0]==='Winter.Skaters')
 const buf=require('node:zlib').inflateSync(Buffer.from(b64,'base64'))
 const v=new Float32Array(buf.buffer,buf.byteOffset,n*4),before=v.slice()
 const local=motion.localSkaters(v)
 assert.deepEqual(v,before)
 for(let i=0;i<140;i++){
   let x=0,y=0
   for(let j=0;j<138;j++){
     const k=(i*138+j)*3
     assert.equal(local[k+2],i)
     if(j<7){x+=local[k];y+=local[k+1]}
   }
   assert.ok(Math.hypot(x,y)<1e-5)
 }
})
