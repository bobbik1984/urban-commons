'use strict'
const assert=require('node:assert/strict')
const test=require('node:test')
const fs=require('node:fs')
const path=require('node:path')
const {check,build,source,read}=require('./north.cjs')
const skip=!['park.js','district-data.js'].every(k=>fs.existsSync(path.join(source,k)))&&'Private V08 assets missing'
test('adapter rejects unknown input and duplicate or missing IDs',()=>{
  assert.throws(()=>read('north.js'),/Unexpected/)
  const anchors=Array.from({length:14},()=>({id:160,x:0,y:0,z:0}))
  assert.throws(()=>check(anchors,[]),/duplicate/)
  assert.throws(()=>check([],[]),/Missing/)
})
let data
test('preserve source dimensions, local origin and active seats',{skip},()=>{
  data=build()
  const {models,scene}=data
  const near=(a,b)=>assert.ok(Math.abs(a-b)<.0001)
  near(Math.max(...models.chair.vertices.map(p=>p[2])),.8255)
  near(Math.max(...models.table.vertices.map(p=>p[2])),.7112)
  const chair=scene.seats.find(c=>c.id===160)
  near(chair.x,15);near(chair.y,38.5)
  assert.equal(scene.tables.length,3)
  assert.ok(scene.buildings.length>0&&scene.trees.every(t=>t.lobes.length===4))
  for(const model of Object.values(models)){
    assert.ok(model.faces.length>100)
    assert.ok(model.faces.flat().every(i=>i>=0&&i<model.vertices.length))
  }
})
test('V08 replay preserves seat contacts and picking alternatives',{skip},()=>{
  const {scene}=data||build(),[base,move,reserve]=scene.variants
  assert.deepEqual(base.visits.filter(v=>v.seat===160).map(v=>v.sit),[725,778])
  assert.equal(move.visits.find(v=>v.pick===718).seat,161)
  assert.ok(!reserve.visits.some(v=>v.seat===160))
  for(const {visits} of scene.variants){
    for(const v of visits){
      assert.ok(scene.seats.some(s=>s.id===v.seat))
      assert.ok(v.frames.length>0)
      assert.ok(v.frames.every((f,i)=>f.length===8&&f.every(Number.isFinite)&&(!i||f[0]>v.frames[i-1][0])))
      const [,x,y,,sit]=v.frames.find(f=>Math.abs(f[0]-v.sit)<.0001)
      assert.ok(Math.hypot(x-v.to.x,y-v.to.y)<.001&&sit===1)
      assert.ok(!visits.some(w=>w!==v&&w.seat===v.seat&&w.pick<v.leave&&w.leave>v.pick))
    }
  }
})
