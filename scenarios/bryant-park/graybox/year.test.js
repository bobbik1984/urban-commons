'use strict'
const assert=require('node:assert/strict'),test=require('node:test')
const y=require('./year.js')
const at=(date,m=900)=>y.at(y.index(date),m)
test('civil dates round trip including DST and reject malformed input',()=>{
 for(let i=0;i<365;i++)assert.equal(y.index(y.date(i)),i)
 for(const d of ['2027-02-29','2026-05-31','2027-06-01',null])assert.throws(()=>at(d),RangeError)
 for(const m of [-1,NaN,1440])assert.throws(()=>y.at(1,m),RangeError)
})
test('trees change continuously across opening, frost and spring',()=>{
 const a=at('2026-10-27'),b=at('2026-10-28')
 assert.ok(a.gold>.5&&a.gold<b.gold&&a.leaves>b.leaves&&a.leaves-b.leaves<.04)
 assert.equal(at('2027-01-20').leaves,0)
 for(let i=y.index('2027-03-01');i<365;i++)assert.equal(y.at(i,900).gold,0)
 assert.ok(at('2027-03-30').buds>0)
 assert.ok(at('2027-04-12').leaves<at('2027-05-12').leaves)
})
test('installation, independent closures, dismantling and lawn recovery',()=>{
 assert.equal(at('2026-10-09').stalls,0)
 assert.ok(at('2026-10-20').stalls>0&&at('2026-10-20').stalls<36)
 assert.equal(at('2026-10-27').skating,false)
 assert.equal(at('2026-10-28').stalls,36)
 assert.ok(at('2027-01-03').trading)
 assert.equal(at('2027-01-04').shops.phase,'remove')
 assert.ok(at('2027-01-13').skating&&at('2027-01-13').stalls===0)
 assert.ok(at('2027-02-28').skating)
 assert.equal(at('2027-03-01').ice.phase,'remove')
 assert.equal(at('2027-03-12').lawn,'restore')
 assert.equal(at('2027-04-20').lawn,'free')
})
test('the screen only exists for the booked hours, including teardown',()=>{
 const phase=m=>at('2026-08-31',m).event?.phase
 assert.deepEqual([839,840,1019,1020,1200,1320,1350,1410].map(phase),
   [undefined,'setup','setup','admit','live','exit','remove',undefined])
 assert.equal(at('2026-08-21',1140).event.kind,'concert')
 assert.equal(at('2026-08-22',1140).event,null)
 assert.ok(at('2026-08-31',1330).event.audience>at('2026-08-31',1340).event.audience)
})
test('seeking in either direction cannot double-book the lawn',()=>{
 const before=at('2026-08-31',1205)
 for(let i=364;i>=0;i--)for(let m=675;m<=1439;m+=19){
   const s=y.at(i,m)
   assert.ok(s.leaves>=0&&s.leaves<=1)
   assert.ok(s.stalls>=0&&s.stalls<=36)
   if(s.lawn!=='free')assert.ok(!s.picnic)
   if(s.event)assert.ok(s.lawn==='reserved'&&!s.skating&&!s.stalls)
   if(s.trading)assert.equal(s.stalls,36)
 }
 assert.deepEqual(at('2026-08-31',1205),before)
})
test('viewer keeps setup, audience, lawn and winter layers mutually consistent',()=>{
 const vm=require('node:vm'),fs=require('node:fs'),path=require('node:path')
 const src=fs.readFileSync(path.join(__dirname,'viewer.js'),'utf8')
 const state=vm.runInNewContext(src.slice(0,src.lastIndexOf('main().catch'))+
   ';(s,n)=>{calendar=s;annual=!!s;return Boolean(visible(n))}',{
   document:{getElementById:()=>({getContext(){}})},parkLife:require('./life.js'),
   parkSun:require('./solar.js'),playbackCache:()=>({})})
 const assertScene=(date,m,on,off)=>{
   const s=at(date,m)
   for(const key of on)assert.equal(state(s,key),true,key)
   for(const key of off)assert.equal(state(s,key),false,key)
 }
 assertScene('2026-08-31',1210,['Summer.Screen','Summer.Row9'],['Summer.Picnic','Summer.Canopy'])
 assertScene('2026-08-21',1140,['Summer.Performers','Summer.Canopy'],['Summer.Screen'])
 assertScene('2026-08-21',840,['Summer.Truss'],['Summer.Row0','Summer.Sound','Summer.PicnicDetail'])
 assertScene('2026-10-19',840,['Winter.Shops','Winter.Deck'],['Summer.Lawn','Winter.Skaters','Winter.Queue'])
 assertScene('2026-12-11',840,['Winter.Shops','Winter.Skaters','Winter.Queue'],['Summer.Picnic'])
 assertScene('2027-01-19',840,['Winter.Skaters'],['Winter.Shops','Summer.Foliage'])
 assertScene('2027-03-30',840,['Summer.Lawn'],['Winter.Deck','Summer.Picnic'])
 assertScene('2027-05-12',840,['Summer.Picnic'],['Winter.Deck','Summer.Screen'])
})
test('the extended observation clock does not change the summer clock',()=>{
 const life=require('./life.js'),a=life.clock(),b=life.clock()
 a.end=1439
 a.seek(1438);a.advance(10)
 b.seek(1439)
 assert.equal(a.minute,1439)
 assert.equal(b.minute,1290)
})
test('stalls are complete consecutive groups in this version of the local park mesh',
 {skip:!require('node:fs').existsSync(require('node:path').join(__dirname,'park.js'))},()=>{
 const text=require('node:fs').readFileSync(require.resolve('./park.js'),'utf8')
 const meshes=JSON.parse(text.slice(text.indexOf('{'),text.lastIndexOf('}')+1)).meshes
 const [,n,count,b64]=meshes.find(m=>m[0]==='Winter.Shops')
 const buffer=require('node:zlib').inflateSync(Buffer.from(b64,'base64'))
 const indices=new Uint32Array(buffer.buffer,buffer.byteOffset+n*16,count)
 assert.equal(count%108,0)
 assert.ok(indices.every((v,i)=>Math.floor(v*36/n)===Math.floor(i*36/count)))
 assert.equal(meshes.find(m=>m[0]==='Winter.Skaters')[1],140*138)
})
test('year controls preserve the summer selection and restore each bookmarked camera',()=>{
 const vm=require('node:vm'),fs=require('node:fs'),path=require('node:path')
 const read=file=>fs.readFileSync(path.join(__dirname,file),'utf8')
 const elements={}
 const element=()=>({dataset:{},append(){},replaceChildren(){},setAttribute(){},getContext(){},clientWidth:1280,clientHeight:720})
 const document={documentElement:{},addEventListener(){},createElement:element,
   getElementById:id=>elements[id]??=element(),querySelectorAll:()=>[]}
 const src=read('viewer.js')
 const state=vm.runInNewContext(src.slice(0,src.lastIndexOf('main().catch'))+
   ';animate={setDay(){}};bind();()=>({day,calendar,cam,preset,time,yearPlay,words})',{
   document,window:{},innerWidth:1280,innerHeight:720,requestAnimationFrame:()=>1,
   parkLife:require('./life.js'),parkSun:require('./solar.js'),parkYear:y,playbackCache:()=>({})})
 const change=(key,value)=>elements[key].onchange({target:{value,validity:{valid:true}}})
 const click=key=>elements[key].onclick()
 change('day','2026-07-03')
 click('annual')
 for(const [key,date,minute] of y.examples){
   change('scenes',key)
   const {day,time,cam,preset,calendar,words}=state()
   assert.equal(day.date,date)
   assert.equal(time.minute,minute)
   assert.deepEqual(calendar,at(date,minute))
   assert.equal(words[key].length,2)
   assert.ok(read('index.html').includes('value="'+preset+'"'))
   click('home')
   assert.deepEqual(state().cam,cam)
 }
 click('cycle')
 assert.equal(state().yearPlay,true)
 change('localDate','2027-01-19')
 assert.equal(state().yearPlay,false)
 assert.equal(state().calendar.skating,true)
 elements.scrub.oninput({target:{valueAsNumber:1320}})
 assert.equal(state().calendar.skating,false)
 click('summer')
 assert.equal(state().day.date,'2026-07-03')
 assert.equal(state().time.minute,1290)
 assert.equal(state().calendar,null)
})
