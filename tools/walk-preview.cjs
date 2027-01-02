'use strict'
const fs=require('node:fs'),path=require('node:path')
const read=file=>fs.readFileSync(path.resolve(__dirname,'..',file),'utf8')
const days=JSON.parse(read('test/media/days.json'))
if(days.length!==16||days.some(d=>d.at(-1)[1]!=='done'))throw Error('Missing walk logs')
const theme=read('test/index.html').match(/:root\{[^}]+\}/)[0]
const html=read('test/walk.template.html')
  .replace('/* theme */',theme)
  .replace('/* traces */',()=>JSON.stringify(days).replaceAll('<','\\u003c'))
  .replace('/* engine */',()=>['year','outing'].map(m=>read('scenarios/bryant-park/graybox/'+m+'.js')).join('\n;\n'))
  .replace(/media\/(walk.mp4|match.jpg)/g,(_,name)=>{
    const file=fs.readFileSync(path.resolve(__dirname,'../test/media',name))
    return 'data:'+(name.endsWith('mp4')?'video/mp4':'image/jpeg')+';base64,'+file.toString('base64')
  })
fs.writeFileSync(path.join(__dirname,'../test/walk.html'),html,'utf8')
