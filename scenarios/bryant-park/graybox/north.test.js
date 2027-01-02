'use strict'
const test=require('node:test')
const assert=require('node:assert/strict')
const fs=require('node:fs'),path=require('node:path'),zlib=require('node:zlib')
const walk=require('./north.js'),life=require('./life.js'),lunch=require('./lunch.js'),sun=require('./solar.js')
const file=path.join(__dirname,'park.js')
const skip=!fs.existsSync(file)&&'Local park.js required'
const near=(x,y,tolerance=.00002)=>assert.ok(Math.abs(x-y)<tolerance,x+' vs '+y)
function read(key){
  const text=fs.readFileSync(file,'utf8')
  const [,count,,encoded]=JSON.parse(text.slice(text.indexOf('{'),text.lastIndexOf('}')+1)).meshes.find(m=>m[0]===key)
  const raw=zlib.inflateSync(Buffer.from(encoded,'base64'))
  return new Float32Array(raw.buffer,raw.byteOffset,count*4)
}
test('north walk rejects incompatible meshes',()=>{
  assert.throws(()=>walk.chairs(new Float32Array(384),()=>{}),/layout/)
  assert.throws(()=>walk.chairs(new Float32Array(15),()=>{}),/buffer/)
  assert.throws(()=>walk.tables(new Float32Array(320),()=>{}),/layout/)
})
test('summer overlay preserves source, IDs and original anchors while fitting 14 seats',{skip},()=>{
  const src=read('Seats'),old=src.slice(),ids=[]
  const {v,anchors}=walk.chairs(src,seat=>ids.push(seat.id))
  assert.deepEqual(src,old)
  assert.deepEqual(ids,[111,112,113,114,115,116,117,118,119,158,159,160,161,162])
  for(const {id,x,y,z,angle} of anchors){
    const base=id*384
    if(!ids.includes(id)){
      assert.deepEqual(v.subarray(base,base+384),src.subarray(base,base+384))
      continue
    }
    const width=[],depth=[],height=[]
    for(let j=48;j<80;j++){
      const k=base+j*4,dx=v[k]-x,dy=v[k+1]-y
      width.push(dx*Math.cos(angle)+dy*Math.sin(angle))
      depth.push(dy*Math.cos(angle)-dx*Math.sin(angle))
      height.push(v[k+2]-z)
    }
    near(Math.max(...width)-Math.min(...width),.4191)
    near(Math.max(...depth)-Math.min(...depth),.3048)
    near(Math.max(...height),.4572)
    near(v[base+95*4+2]-z,.8255)
  }
  near(anchors[160].x,15);near(anchors[160].y,38.5)
})
test('all three summer table tops fit the reference and support the book and cup',{skip},()=>{
  const src=read('Tables'),old=src.slice(),tables=[]
  const v=walk.tables(src,(...t)=>tables.push(t))
  assert.deepEqual(src,old)
  assert.equal(tables.length,3)
  for(const [x,y,z,props] of tables){
    const nearTop=[]
    for(let k=0;k<v.length;k+=4){
      const d=Math.hypot(v[k]-x,v[k+1]-y)
      if(d>.5||v[k+2]<z+.7112-.0001)continue
      nearTop.push(d)
      assert.ok(d<=.30165)
    }
    near(Math.max(...nearTop),.301625)
    assert.equal(nearTop.length,props?64:16)
  }
})
test('lunch pelvis contacts the seat through the breathing cycle',()=>{
  const seat={id:160,x:15,y:38.5,angle:Math.PI+.05}
  const [visit]=lunch.plan([seat],sun.summer,()=>()=>0,undefined,[[718,15,1,30]]).visits
  const actor={id:0,lunch:visit,z:.016,waist:.9,lean:.032,elbow:.07,top:1.38}
  const data=new Float32Array(life.stride*4)
  for(let frame=0;frame<150;frame++){
    life.pose(data,actor,frame/30,735)
    near(data[11]+actor.waist-.094,.016+walk.size.height,.002)
  }
})

test('hinge is on both crossed rails rather than below the intersection',()=>{
  const [t,h]=walk.pivot()
  near(t,-.205+(h-.011)*.337/(.424-.011))
  near(t,.205-(h-.011)*.452/(walk.size.back-.009-.011))
})
