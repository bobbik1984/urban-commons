'use strict'
// Local adapter. The private mesh never needs to enter version control.
const fs=require('node:fs'),path=require('node:path'),zlib=require('node:zlib')
const {createHash}=require('node:crypto')
const north=require('../scenarios/bryant-park/graybox/north')
const sun=require('../scenarios/bryant-park/graybox/solar')
const lunch=require('../scenarios/bryant-park/graybox/lunch')
const source=path.resolve(__dirname,'../scenarios/bryant-park/graybox')
const hashes={
  'park.js':'16ba31a3e52aa0ebe9c7235d13f20fdd5815d6a5687054e69bfff4ddc6e015fa',
  'district-data.js':'2738649dd45bd5d7f5645cb69275e446886bfe09bc5e75f30cf10375e4503b5b'
}
function read(name,dir=source){
  const bytes=fs.readFileSync(path.join(dir,name))
  if(createHash('sha256').update(bytes).digest('hex')!==hashes[name])throw Error('Unexpected V08 data: '+name)
  const text=bytes.toString('utf8')
  return JSON.parse(text.slice(text.indexOf('{'),text.lastIndexOf('}')+1))
}
function mesh(data,name){
  const [,n,count,encoded]=data.meshes.find(m=>m[0]===name)
  const b=zlib.inflateSync(Buffer.from(encoded,'base64'))
  return {v:new Float32Array(b.buffer,b.byteOffset,4*n),idx:new Uint32Array(b.buffer,b.byteOffset+16*n,count)}
}
function center(v,start,n){
  const p=[0,0,0]
  for(let i=start;i<start+n;i++)for(let j=0;j<3;j++)p[j]+=v[i*4+j]/n
  return p
}
function treesOf(data){
  const trunks=mesh(data,'Trunks').v,leaves=mesh(data,'Summer.Crowns').v,trees=[]
  for(let i=0;i<477;i++){
    const [x,y]=center(trunks,i*52,8)
    if(Math.abs(x-15)>23||Math.abs(y-38.5)>18)continue
    const lobes=[]
    for(let k=0;k<4;k++){
      const start=(4*i+k)*42,p=center(leaves,start,42)
      let sum=0
      for(let j=start*4;j<(start+42)*4;j+=4)
        sum+=Math.hypot(leaves[j]-p[0],leaves[j+1]-p[1],leaves[j+2]-p[2])
      lobes.push([...p,sum*.78/42])
    }
    trees.push({id:i,x,y,lobes})
  }
  return trees
}
// Keep the source Z-up convention until the GLB exporter or Godot boundary.
function template(v,idx,start,count,{x,y,z,angle=0}){
  const vertices=[],faces=[],c=Math.cos(angle),s=Math.sin(angle)
  for(let j=start*4;j<(start+count)*4;j+=4){
    const dx=v[j]-x,dy=v[j+1]-y
    vertices.push([dx*c+dy*s,dy*c-dx*s,v[j+2]-z])
  }
  for(let i=0;i<idx.length;i+=3){
    if(idx[i]<start||idx[i]>=start+count)continue
    const face=[idx[i]-start,idx[i+1]-start,idx[i+2]-start]
    if(face.some(n=>n<0||n>=count))throw Error('Cross-object triangle')
    faces.push(face)
  }
  return {vertices,faces}
}
function check(seats,tables){
  const ids=new Set(seats.map(s=>s.id))
  if(seats.length!==14||ids.size!==14||![111,112,113,114,115,116,117,118,119,158,159,160,161,162].every(id=>ids.has(id)))
    throw Error('Missing or duplicate north chair')
  if(tables.length!==3||[...tables,...seats].some(s=>![s.x,s.y,s.z].every(Number.isFinite)))throw Error('Invalid north placement')
}
// The controls select a complete replay, including V08's clearance corrections.
// Keep seated spans sparse. Moving spans sample at 20 Hz per simulated minute.
function replay(available,trees,mode){
  const lobes=trees.flatMap(t=>t.lobes)
  const seats=available.map(s=>s.id===160&&mode==='move'?{...s,x:22.5}:s)
  const blocked=mode==='reserve'?new Set([160]):new Set()
  const plan=lunch.plan(seats,sun.summer,light=>sun.shade(lobes,light),blocked)
  const visits=[]
  for(const v of plan.visits){
    if(v.seat<158||v.seat>162)continue
    const {id,seat,pick,sit,leave,from,to,shadeHits}=v
    const frames=[]
    for(let tick=Math.floor((pick-18)*20);tick<=Math.ceil((leave+19)*20);tick++){
      const m=tick/20
      if(m>sit+.05&&m<leave-.05)continue
      const p=lunch.pose(v,m)
      if(!p||p.y>54||p.x< -4||p.x>34)continue
      frames.push([m,p.x,p.y,p.yaw,p.sit,p.carry,p.dist,p.speed])
    }
    visits.push({id,seat,pick,sit,leave,from,to,shadeHits,frames})
  }
  return {mode,visits}
}
function build(){
  const data=read('park.js'),trees=treesOf(data)
  const chairs=mesh(data,'Seats'),desks=mesh(data,'Tables')
  const seats=[],tables=[]
  const {v,anchors}=north.chairs(chairs.v,s=>seats.push(s))
  const vt=north.tables(desks.v,(x,y,z,props)=>tables.push({x,y,z,props}))
  check(seats,tables)
  const t=tables[0]
  let start=0
  while(start<vt.length/4){
    const [x,y]=center(vt,start,12)
    if(Math.hypot(t.x-x,t.y-y)<.0001)break
    start+=Math.abs(vt[(start+80)*4+2]-vt[start*4+2]-.775)<.001?128:80
  }
  if(start>=vt.length/4)throw Error('Unknown table offset')
  const models={chair:template(v,chairs.idx,160*96,96,anchors[160]),table:template(vt,desks.idx,start,80,t)}
  const available=anchors.filter(s=>Math.abs(s.y-38.5)<.05&&
    [-45,-40,-35,-25,-20,-5,0,5,10,15,20,25,30,40,50].includes(Math.round(s.x)))
  const variants=['base','move','reserve'].map(k=>replay(available,trees,k))
  const sunlight=Array.from({length:171},(_,i)=>sun.summer.position(i+700))
  const buildings=read('district-data.js').buildings.map(([id,height,,loops,cap])=>({id,height:height||18,loops,cap}))
  return {models,scene:{version:1,date:sun.summer.date,units:'m',up:'Z',seats,tables,trees,variants,sunlight,buildings}}
}
if(require.main===module){
  const {models,scene}=build()
  const write=(file,data)=>{
    const dest=path.resolve(__dirname,'..',file)
    fs.mkdirSync(path.dirname(dest),{recursive:true})
    fs.writeFileSync(dest,JSON.stringify(data,(_k,x)=>typeof x==='number'?+x.toFixed(6):x),'utf8')
  }
  write('.local/north-furniture.json',models)
  write('godot/runtime/north.json',scene)
  for(const {mode,visits} of scene.variants)console.log(mode,visits.map(v=>[v.seat,v.sit,v.to.x.toFixed(1)]))
}
module.exports={check,build,read,source,treesOf}
