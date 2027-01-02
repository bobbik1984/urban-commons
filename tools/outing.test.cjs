const {test}=require('node:test')
const assert=require('node:assert/strict')
const {simulate}=require('../scenarios/bryant-park/graybox/outing')
const year=require('../scenarios/bryant-park/graybox/year')
const show=year.at(year.index('2026-08-31'),1200).event
const lunch=[[725,'eat'],[755,'drop'],[765,'done']]
test('Same commuter, changing plans and repeatable decision records',()=>{
  const routes=new Set(),actions=new Set()
  for(let day=1;day<=128;day++){
    const run=simulate(lunch,day,{show})
    assert.deepEqual(run,simulate(lunch,day,{show}))
    const log=run.events
    const keys=log.map(e=>e[1])
    routes.add(keys.join('-'))
    keys.forEach(k=>actions.add(k))
    assert.equal(keys.at(-1),'subway')
    assert.ok(log.at(-1)[0]<=1350)
    assert.ok(log.find(e=>e[1]==='office')[0]<=800)
    assert.ok(log.every(([t],i)=>!i||t>=log[i-1][0]))
    if(keys.includes('movie')){
      assert.deepEqual(log.slice(-3),[[show.show,'movie'],[show.finish,'exit'],[show.finish+9,'subway']])
    }
  }
  assert.ok(routes.size>=6)
  for(const key of ['library','movie','dinner','friend'])assert.ok(actions.has(key))
})
test('No waiting for a cancelled, full or too late screening. Respect closed library and remaining time',()=>{
  for(let day=1;day<=64;day++){
    for(const options of [{show,full:true},{show:null},{show,homeBy:1200}]){
      const run=simulate(lunch,day,options)
      assert.ok(!run.events.some(e=>['lawn','movie','exit'].includes(e[1])))
    }
    for(const options of [{library:false},{returnBy:780}]){
      assert.ok(!simulate(lunch,day,options).events.some(e=>e[1]==='library'))
    }
  }
  assert.throws(()=>simulate([],1),RangeError)
  assert.throws(()=>simulate(lunch,1,{show:{...show,finish:0}}),RangeError)
})
