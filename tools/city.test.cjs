'use strict'
const test=require('node:test')
const assert=require('node:assert/strict')
const fs=require('node:fs'),path=require('node:path')
const {city,calendar}=require('./city.cjs')
const root=path.resolve(__dirname,'..')
test('calendar light samples, season boundaries and separate local solar frames',()=>{
  const dates=calendar()
  assert.equal(dates.length,365)
  for(const day of dates){
    for(const sun of [day.light,day.uk]){
      assert.equal(sun.length,73)
      assert.ok(sun.flat().every(Number.isFinite))
    }
  }
  assert.ok(dates[21].light[24][0]>dates[21].uk[24][0])
  assert.equal(dates[230].ice,'open')
  assert.equal(dates[230].stalls,0)
  assert.equal(dates[300].lawn,'restore')
})
test('V17 labels and export presets cover both local modes',()=>{
  const {zh,en}=JSON.parse(fs.readFileSync(path.join(root,'godot/city/labels.json'),'utf8'))
  assert.deepEqual(Object.keys(zh).sort(),Object.keys(en).sort())
  assert.deepEqual(Object.keys(zh.actions).sort(),Object.keys(en.actions).sort())
  for(const key in en)if(Array.isArray(en[key]))assert.equal(en[key].length,zh[key].length)
  const presets=fs.readFileSync(path.join(root,'godot/export_presets.cfg'),'utf8')
  assert.equal(presets.match(/runtime\/\*\.json/g).length,2)
  assert.doesNotMatch(presets,/password|keystore/i)
})
test('Verified mesh adapter preserves local scale, RGBA, and dynamic layer separation',
  {skip:!fs.existsSync(path.join(root,'scenarios/bryant-park/graybox/park.js'))},()=>{
    const {layers,buildings,layouts,calendar:days}=city()
    assert.equal(layouts.flat().length,24)
    assert.ok(new Set(days[21].shade).size>4)
    assert.ok(days[230].shade.every(v=>!v))
    for(const name of ['Library','Winter.Shops','Trunks','Fountain','Paving']){
      const [v,c,i]=layers[name].map(t=>Buffer.from(t,'base64'))
      assert.equal(v.length,c.length*3)
      assert.equal(i.length%12,0)
    }
    assert.ok(buildings.length>0)
    assert.equal(layers.Visitors,undefined)
    assert.equal(layers['Winter.Queue'],undefined)
  })

test('Street joins survive reordering and reject an ambiguous footprint',()=>{
  const {streets}=require('./streets.cjs')
  const a=['a',20,1910,[[[1,2]]]],b=['b',30,1975,[[[5,8]]]]
  const d={buildings:[b,a],trees:[],bus:[],subway:[[1,2,'Stair'],[9,10,'Easement']]}
  const result=streets(d)
  assert.deepEqual(result.blocks['1.000,2.000,20.00'],['a',1910])
  assert.deepEqual(result.stairs,[[1,2]])
  assert.throws(()=>streets({...d,buildings:[a,a]}),/Duplicate footprint/)
})
test('Mapped buildings keep heights and join street metadata',
  {skip:!fs.existsSync(path.join(root,'scenarios/bryant-park/graybox/district-data.js'))},()=>{
    const {streets}=require('./streets.cjs')
    const district=require('./north.cjs').read('district-data.js')
    const map=streets(district)
    assert.equal(Object.keys(map.blocks).length,204)
    assert.equal(map.trees.length,88)
    const heights=new Map(district.buildings.map(b=>[String(b[0]),b[1]]))
    assert.equal(heights.get('2570'),97.56)
    assert.equal(heights.get('53917'),191.03)
    assert.equal(heights.get('1213537'),270.59)
})
