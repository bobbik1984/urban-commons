'use strict'
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto')
const root=path.resolve(__dirname,'..')
const read=(name)=>fs.readFileSync(path.join(root,name),'utf8')
const [dir,url,qrPackage]=process.argv.slice(2)
if(!dir||new URL(url).protocol!=='https:'||!qrPackage)throw Error('Expected site directory, HTTPS URL and QRCode module path')
const QR=require(path.resolve(qrPackage))
const qr=new QR(-1,require(path.resolve(qrPackage,'QRErrorCorrectLevel')).M)
qr.addData(url);qr.make()
const size=qr.getModuleCount()+8
const cells=qr.modules.map((row,y)=>row.map((cell,x)=>cell?'M'+(4+x)+' '+(4+y)+'h1v1h-1z':'').join('')).join('')
const code='<svg viewBox="0 0 '+size+' '+size+'" shape-rendering="crispEdges" aria-hidden="true"><path fill="currentColor" d="'+cells+'"/></svg>'
const cfg=read('godot/export_presets.cfg').split('[preset.1.options]')[1]
const version=cfg.match(/version\/name="([\d.]+)"/)[1]
const file='UrbanCommons-'+version+'-arm64.apk'
const apk=fs.readFileSync(path.join(dir,file))
const hash=crypto.createHash('sha256').update(apk).digest('hex')
const proof=fs.readFileSync(path.join(dir,'../verify.txt'),'utf8')
const cert=proof.match(/Signer #1 certificate SHA-256 digest: ([a-f0-9]{64})/)[1]
if(!proof.includes('Verified using v2 scheme (APK Signature Scheme v2): true')||fs.readFileSync(path.join(dir,'SHA256SUMS'),'utf8').trim()!==hash+'  '+file)throw Error('Verification mismatch')
const labels=JSON.parse(read('test/android.locale.json'))
const template=read('test/android.template.html')
for(const [,id] of template.matchAll(/data-i="(\w+)"/g)){
  if(!labels.en[id]||!labels.zh[id])throw Error(id)
}
const out=template.replace('/* palette */',read('test/index.html').match(/:root\{[^}]+\}/)[0])
 .replace('/* translations */',JSON.stringify(labels)).replace('<!-- QR -->',code)
 .replace('__CODE__',cfg.match(/version\/code=(\d+)/)[1])
 .replace('__APK__',file).replace('__SIZE__',(apk.length/1e6).toFixed(1)).replace('__VERSION__',version)
 .replace('__HASH__',hash).replace('__CERT__',cert)
fs.writeFileSync(path.join(dir,'index.html'),out,'utf8')
