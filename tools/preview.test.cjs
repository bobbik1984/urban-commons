'use strict'
const {test}=require('node:test')
const assert=require('node:assert/strict')
const fs=require('node:fs')
const path=require('node:path')
const vm=require('node:vm')
const {inline}=require('./preview.cjs')
const dir=path.resolve(__dirname,'../test')
const html=fs.readFileSync(path.join(dir,'index.html'),'utf8')
const script=html.match(/<script>([^]*?)<\/script>/)[1]
test('gallery language coverage, syntax and local paths',()=>{
  new vm.Script(script)
  const {assets,texts}=vm.runInNewContext(script.slice(0,script.indexOf('let language='))+';({assets,texts})')
  assert.deepEqual(Object.keys(texts.zh).sort(),Object.keys(texts.en).sort())
  for(const lang of Object.values(texts)){
    for(const [,key] of html.matchAll(/data-t="(\w+)"/g))assert.ok(lang[key])
    for(const key of ['titles','short','descriptions'])assert.equal(lang[key].length,assets.current.length+1)
  }
  assert.equal(assets.current.length,assets.previous.length)
  assert.equal(assets.current.length,assets.clear.length)
  assert.doesNotMatch(html,/https?:\/\//)
})
test('refuse missing or duplicated media',()=>{
  assert.throws(()=>inline(html.replace('media/lunch.mp4',''),dir),/Unexpected/)
  assert.throws(()=>inline(html.replace('media/old1.jpg','media/old0.jpg'),dir),/Unexpected/)
})
test('offline copy embeds all review images and the clip',{skip:!fs.existsSync(path.join(dir,'media/lunch.mp4'))},()=>{
  const standalone=inline(html,dir)
  assert.equal(standalone.split('data:image/jpeg;base64,').length,11)
  assert.equal(standalone.split('data:video/mp4;base64,').length,2)
  assert.doesNotMatch(standalone,/"media\//)
  assert.equal(standalone===fs.readFileSync(path.join(dir,'bryant-park.html'),'utf8'),true)
})
