'use strict'
const {test} = require('node:test')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const {execFileSync} = require('node:child_process')
const file = name => path.resolve(__dirname, '..', name)
const read = name => fs.readFileSync(file(name),'utf8')

test('Android download page has a translated label for each section and no remote scripts',()=>{
  const page=read('test/android.template.html')
  const {zh,en}=JSON.parse(read('test/android.locale.json'))
  const ids=Array.from(page.matchAll(/data-i="(\w+)"/g),m=>m[1])
  assert.deepEqual(ids.sort(),Object.keys(zh).sort())
  assert.deepEqual(Object.keys(en).sort(),Object.keys(zh).sort())
  for (const id of ids) assert.ok(zh[id].trim() && en[id].trim())
  assert.doesNotMatch(page,/<script[^>]+src=/)
  assert.match(page,/href="__APK__" download/)
})

test('APK is an isolated unsigned ARM64 export until independently signed',()=>{
  const preset=read('godot/export_presets.cfg').split('[preset.1.options]')[1]
  assert.equal(preset.match(/architectures\/[\w-]+=true/g).join(''),'architectures/arm64-v8a=true')
  assert.match(preset,/package\/signed=false/)
  assert.doesNotMatch(preset,/keystore\//)
  assert.ok(read('godot/project.godot').includes('textures/vram_compression/import_etc2_astc=true'))
  const version=preset.match(/version\/name="(.+)"/)[1]
  assert.ok(read('godot/project.godot').includes('config/version="'+version+'"'))
})

test('Download page rejects non-HTTPS distribution',()=>{
  assert.throws(()=>execFileSync(process.execPath,[file('tools/android-page.cjs'),'.','file:///','none'],{stdio:'pipe'}),/Expected site directory/)
})
