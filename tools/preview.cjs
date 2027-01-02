'use strict'
// Inline only the eleven local review assets explicitly listed by the gallery.
const path=require('node:path')
const fs=require('node:fs')
function inline(html,dir){
  const names=html.match(/media\/[\w.-]+\.(?:jpg|mp4)/g)||[]
  if(names.length!==11||new Set(names).size!==11)throw Error('Unexpected review media list')
  return html.replace(/media\/[\w.-]+\.(?:jpg|mp4)/g,name=>{
    const data=fs.readFileSync(path.join(dir,name))
    const movie=name.endsWith('.mp4')
    if(movie?data.toString('ascii',4,8)!=='ftyp':data.readUInt16BE(0)!==0xffd8)throw Error('Invalid review media: '+name)
    return 'data:'+(movie?'video/mp4':'image/jpeg')+';base64,'+data.toString('base64')
  })
}
if(require.main===module){
  const root=path.resolve(__dirname,'../test')
  const output=inline(fs.readFileSync(path.join(root,'index.html'),'utf8'),root)
  fs.writeFileSync(path.join(root,'bryant-park.html'),output,'utf8')
}
module.exports={inline}
