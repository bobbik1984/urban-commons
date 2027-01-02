'use strict'
const {test} = require('node:test')
const assert = require('node:assert/strict')
const {places, resolve, permitted} = require('./bindings.js')
const [bp, rail, lawn] = places
const street = p => ({...p, segment:p.street.segment})
test('wrong city, park, zone, season or slot never inherits a look', () => {
  for (const k of ['city', 'site', 'zone', 'period'])
    assert.equal(resolve({...bp,[k]:'unlisted'}, 'seat').status, 'unknown')
  for (const slot of ['lamp', 'constructor', 'toString'])
    assert.equal(resolve(bp, slot).status, 'unknown')
  for (const slot of ['seat','plants'])
    assert.equal(new Set(places.map(p => resolve(p,slot).form)).size, 3)
})
test('a fixed bench cannot move and a rental seat needs permission', () => {
  const [chair, bench, deck] = places.map(p => resolve(p,'seat'))
  assert.ok(permitted(chair,'move'))
  assert.ok(permitted(bench,'sit'))
  assert.ok(!permitted(bench,'move'))
  assert.ok(!permitted(deck,'sit'))
  assert.ok(permitted(deck,'hire'))
  assert.ok(permitted(deck,'sit',{hired:true}))
  for (const seat of [chair,bench,deck])
    for (const action of ['hire','move','sit'])
      assert.ok(!permitted(seat,action,{occupied:true,hired:true}))
})
test('planting and actual shade are distinct', () => {
  assert.ok(!permitted(resolve(bp,'plants'),'shade'))
  assert.ok(permitted(resolve(lawn,'plants'),'shade',{inShadow:true}))
  assert.ok(!permitted(resolve(rail,'plants'),'shade',{inShadow:true}))
})
test('street, route, traffic side and availability constrain the study', () => {
  for (const slot of ['taxi','bus']) {
    assert.equal(resolve(bp,slot).status,'unknown')
    assert.equal(resolve(street(rail),slot).status,'excluded')
    assert.equal(resolve({...rail,segment:'w42'},slot).status,'unknown')
    assert.notEqual(resolve(street(bp),slot).form,resolve(street(lawn),slot).form)
  }
  assert.notEqual(bp.street.traffic,lawn.street.traffic)
  assert.equal(resolve({...street(bp),route:'M42'},'bus').status,'study')
  assert.equal(resolve({...street(bp),route:'wrong'},'bus').status,'unknown')
  assert.equal(resolve({...street(lawn),route:'M42'},'bus').status,'unknown')
  assert.ok(!permitted(resolve(street(bp),'bus'),'board'))
  const cab = resolve(street(lawn),'taxi')
  assert.ok(!permitted(cab,'hail'))
  assert.ok(permitted(cab,'hail',{available:true}))
})

test('switching views redraws the page and going back to the seat retains the move', () => {
  const fs = require('node:fs'), vm = require('node:vm')
  const html = fs.readFileSync(require.resolve('./index.html'),'utf8')
  const nodes = {}, cards = [], events = {}
  const node = k => nodes[k] ??= {setAttribute(){}}
  nodes.main = {classList:{toggle(){}},replaceChildren(){cards.length=0},append(card){cards.push(card)}}
  const document = {
    activeElement:{},documentElement:{},getElementById:node,querySelector:node,
    createElement:()=>({lastChild:{append(b){nodes[b.id]=b}}})
  }
  const location = {hash:''}
  vm.runInNewContext(html.split('<script>')[1].split('</script>')[0], {
    document, location, placeStudy:require('./bindings.js'),
    window:{addEventListener:(name,fn)=>events[name]=fn}
  })
  const first = cards[0].innerHTML
  nodes.move0.onclick()
  const moved = cards[0].innerHTML
  assert.notEqual(moved,first)
  nodes.seat0.onclick()
  assert.match(cards[0].innerHTML,/#diner/)
  nodes.street.onclick()
  nodes.garden.onclick()
  nodes.seat0.onclick()
  assert.equal(cards[0].innerHTML,moved)
  nodes.seat2.onclick()
  assert.doesNotMatch(cards[2].innerHTML,/#recline/)
  nodes.seat2.onclick()
  assert.match(cards[2].innerHTML,/#recline/)
  location.hash='#street'
  events.hashchange()
  assert.match(cards[0].innerHTML,/#yellow-cab/)
  assert.match(cards[1].innerHTML,/#upper/)
  assert.match(cards[2].innerHTML,/#double-deck/)
  location.hash='#blind'
  events.hashchange()
  assert.doesNotMatch(cards[0].innerHTML,/Bryant Park/)
  nodes.reset.onclick()
  assert.equal(cards[0].innerHTML,first)
  nodes.lang.onclick()
  assert.equal(document.documentElement.lang,'en')
  assert.match(cards[0].innerHTML,/NORTH WALK/)
})
