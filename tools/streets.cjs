// Join by footprint, not by array position. Retain the original dataset IDs.
const {read}=require('./north.cjs')
const fs=require('node:fs'),path=require('node:path')
function streets(d){
  const blocks={}
  for(const [id,height,built,loops] of d.buildings){
    if(!(height>0))continue
    const [x,y]=loops[0][0],key=[x.toFixed(3),y.toFixed(3),height.toFixed(2)].join(',')
    if(blocks[key])throw Error('Duplicate footprint '+key)
    blocks[key]=[String(id),built||0]
  }
  return {blocks,trees:d.trees,bus:d.bus,stairs:d.subway.filter(p=>p[2]==='Stair').map(p=>p.slice(0,2))}
}
function write(){
  const dest=path.resolve(__dirname,'../godot/runtime/streets.json')
  fs.writeFileSync(dest,JSON.stringify(streets(read('district-data.js'))),'utf8')
}
if(require.main===module)write()
module.exports={streets,write}
