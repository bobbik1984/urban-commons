// Adapt verified meshes and the existing civil calendar. No original images or GLBs are written.
const {read,treesOf}=require('./north.cjs')
const {inflateSync}=require('node:zlib')
const fs=require('node:fs'),path=require('node:path')
const year=require('../scenarios/bryant-park/graybox/year.js')
const sun=require('../scenarios/bryant-park/graybox/solar.js')
function calendar(){
  return Array.from({length:year.days},(_,i)=>{
    const d=sun.day(year.date(i)), state=year.at(i,720)
    const london=sun.day(year.date(i),{latitude:51.5,longitude:-0.14,zone:'Europe/London',north:90})
    const sample=day=>Array.from({length:73},(_,j)=>{
      const {altitude,yaw}=day.position(360+15*j)
      return [+altitude.toFixed(3),+yaw.toFixed(3)]
    })
    return {date:d.date,weekday:d.workday,light:sample(d),uk:sample(london),ice:state.ice.phase,shops:state.shops.phase,stalls:state.stalls,
      lawn:state.lawn,gold:state.gold,leaves:state.leaves}
  })
}
function city(){
  const layers={}
  const source=read('park.js')
  for(const [name,n,c,s] of source.meshes){
    if(/Guide|Visitors|Skaters|Traffic|People|Picnic|Carried|Queue|Watch|Skyline/.test(name))continue
    const b=inflateSync(Buffer.from(s,'base64'))
    if(b.length!==16*n+4*c||c%3)throw Error(name)
    // Godot axes: east, up, -north. Godot front faces are clockwise.
    const positions=Buffer.alloc(n*12),colors=Buffer.alloc(n*4)
    for(let j=0;j<n;j++){
      positions.writeFloatLE(b.readFloatLE(j*16),12*j)
      positions.writeFloatLE(b.readFloatLE(j*16+8),12*j+4)
      positions.writeFloatLE(-b.readFloatLE(j*16+4),12*j+8)
      colors.writeUInt32LE((b.readUInt32LE(j*16+12)|0xff000000)>>>0,j*4)
    }
    const indices=b.subarray(n*16)
    for(let i=0;i<c;i+=3){
      const a=indices.readUInt32LE(i*4),z=indices.readUInt32LE(i*4+8)
      if(Math.max(a,z,indices.readUInt32LE(i*4+4))>=n)throw Error('Index outside '+name)
      indices.writeUInt32LE(a,i*4+8);indices.writeUInt32LE(z,i*4)
    }
    layers[name]=[positions,colors,indices].map(buffer=>buffer.toString('base64'))
  }
  const days=calendar(), crowns=treesOf(source).flatMap(t=>t.lobes)
  const layouts=[false,true].map(cluster=>Array.from({length:12},(_,i)=>cluster?
    [14+(Math.floor(i/4)-1)*3.8+Math.cos(i*Math.PI/2)*1.02,38.5+Math.sin(i*Math.PI/2)*1.02]:
    [14+(i%6-2.5)*1.4,38.5+Math.floor(i/6)*1.65]))
  for(const day of days){
    day.shade=day.light.map(([altitude,yaw])=>{
      if(altitude<=0||day.leaves<0.25)return 0
      const hits=sun.shade(crowns,{altitude,yaw})
      return layouts.flat().reduce((mask,[x,y],i)=>hits(x,y)>0?mask|(1<<i):mask,0)
    })
  }
  return {layers,layouts,calendar:days,buildings:read('district-data.js').buildings.filter(b=>b[1]>0).map(b=>[b[1],b[3],b[4]])}
}
if(require.main===module){
  const dest=path.resolve(__dirname,'../godot/runtime/city.json')
  const binary=JSON.stringify(city())
  fs.mkdirSync(path.dirname(dest),{recursive:true})
  fs.writeFileSync(dest,binary,'utf8')
  require('./streets.cjs').write()
  console.log('City bytes',binary.length)
}
module.exports={city,calendar}
