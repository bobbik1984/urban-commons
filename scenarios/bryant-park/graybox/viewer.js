'use strict'
const $=id=>document.getElementById(id)
const words={
 annual:['四季','Year'],annualTime:['纽约当地时间','New York local time'],cycle:['推演全年','Play year'],stop:['停止推演','Stop year'],
 glide:['冰上近景','On the ice'],selectDay:['选择观察日','Jump to a scene'],setupDay:['搭建舞台','Stage build'],movie:['露天电影','Movie night'],concert:['草坪演出','Performance'],admit:['观众入场','Admission'],exit:['散场','Exit'],live:['进行中','Live'],
 build:['冬季搭建','Winter build'],autumn:['林下秋叶','Autumn leaves'],open:['冬季开场','Winter opening'],market:['节日市集','Holiday market'],rink:['溜冰场','Ice rink'],spring:['春日返青','Spring green'],restoreLawn:['草坪养护','Lawn recovery'],
 setup:['搭建','Setup'],remove:['拆场','Removal'],operating:['开放','Open'],closed:['闭场','Closed'],sample:['推演','Study'],ordinary:['日常开放','Regular day'],golden:['转黄','Autumn'],bare:['落叶期','Bare trees'],green:['绿荫','Leafy'],buds:['新叶','New leaves'],
 clock:['夏日时刻','Summer time'],play:['继续','Play'],pause:['暂停','Pause'],
 rate:['日照与午餐速度','Sun & lunch speed'],night:['重看午间','Replay lunch'],
 flat:['正交','Orthographic'],lens:['轻透视','Perspective'],projection:['切换投影方式','Toggle projection'],
 Lunch:['绿椅午餐','Lunch in the grove'],
 NorthMeal:['北侧 · 午餐近景','North · lunch close-up'],Cafe:['北侧 · 圆桌','North · tables'],Planes:['北侧 · 林荫道','North · promenade'],
 lunchInfo:['午餐试设 · 在座 / 空椅','Lunch sample · seated / free'],
 date:['纽约 · 夏日日期','NYC · Summer date'],
 weekend:['周末 · 无写字楼午餐客流','Weekend · No office lunch wave'],
 bearings:['太阳方位 / 高度','Sun azimuth / elevation'],
 flow:['喷泉广场','Fountain plaza'],promenade:['东露台步道','Terrace walk'],event:['草坪西侧舞台','West stage'],ice:['中央草坪全景','Lawn overview'],tree:['树冠与步道','Canopy and path'],
 Lawn:['树荫下看草坪','Lawn from the shade'],
 neighborhood:['周边街区','City views'],Midtown:['中城街区','Midtown'],North:['42 街 · 北侧','42nd St · North'],South:['40 街 · 南侧','40th St · South'],Sixth:['第六大道 · 地铁口','Sixth Ave · Subway'],Fifth:['第五大道 · 图书馆','Fifth Ave · Library'],
 cut:['淡化遮挡建筑','Fade obstructions'],cast:['楼群投影','Tower shadows'],transit:['地铁口与公交站','Transit entrances'],
 surroundings:['楼高固定。挡住视线的近楼会淡出，关闭淡化可查看完整街墙。','Heights stay fixed. Turn off fading to see the entire street wall.'],
 fallback:['未载入街区数据，当前使用原版公园。','Street data missing. Using original park.'],
 Terrace:['露台近景','Terrace'],
 summer:['夏日','Summer'],winter:['冬季高峰','Winter peak'],Operations:['经营视角','Operations'],Grove:['林下近景','Grove'],Market:['市集边缘','Rink edge'],Aerial:['鸟瞰欣赏','Panorama'],Plan:['校核平面','Plan'],
 layers:['模型图层','Model layers'],hide:['隐藏界面','Hide UI'],restore:['返回工作位置','Back to work'],
 sky:['周边楼体','Surroundings'],leaves:['树冠','Tree crowns'],figures:['人物','People'],seats:['公共桌椅','Tables & chairs'],boards:['冰场护栏','Rink boards'],shops:['节庆摊位','Shops'],queue:['排队人群','Queues'],watch:['围观人群','Spectators'],route:['通行带示意','Test corridor'],outline:['草坪边界对照','Lawn outlines'],shade:['日照投影','Cast shadows'],
 normal:['米制场景。拖动旋转，双击改变观察中心。','Metric scene. Drag to orbit, double click to refocus.'],
 peak:['36 摊 · 每摊 15 人。队尾距冰面 1.5 m，尚未扣除护栏和围观占地。','36 stands, 15 per line. The 1.5 m gap excludes boards and spectators.'],
 view:['欣赏视角。返回工作位置可恢复上次的机位与缩放。','Panorama. Back to work restores your previous view.'],
 check:['橙线为 OSM 草坪，浅红框为园方尺寸示意。平面图中边线透过树冠显示。','Orange: OSM lawn. Clay: published size guide. Plan outlines show through trees.'],
 controls:['拖动旋转　·　右键平移　·　滚轮缩放　·　双击定位　·　H 隐藏','Drag to orbit · Right drag to pan · Scroll to zoom · Double click to center · H to hide'],
 width:['视宽','Width'],error:['模型加载失败，请用支持 WebGL 2 的浏览器打开并保留同目录的 park.js。','Open with WebGL 2 and keep park.js beside this file.'],
 home:['重置当前机位','Reset view'],out:['拉远','Zoom out'],in:['拉近','Zoom in'],reveal:['显示界面','Show UI']
}
const time=parkLife.clock()
let day=parkSun.summer
let animate,previous=0,perspective=false
let annual=false,calendar=null,yearPlay=false,yearIndex=0,dayProgress=0
let summerDate=day.date
const seasonalViews={
 flow:[-53,1,1.3,238,38,44],promenade:[61,0,1.55,162,43,32],glide:[4,.4,1,303,38,66],
 event:[-23,3,4.74,336,23,52],ice:[4,0,1,302,37,104],tree:[15,38.5,1.1,257,32,18]
}
function setDate(i){
 yearIndex=i;day=parkSun.day(parkYear.date(i))
 if(i<92)animate.setDay(day)
 dirty=true
}
function yearUI(){
 const s=calendar
 $('almanac').hidden=!annual
 if(!annual)return
 if(document.activeElement!==$('localDate')||yearPlay)$('localDate').value=day.date
 $('dates').value=yearIndex
 $('cycle').textContent=T(yearPlay?'stop':'cycle')
 for(const k of ['localDate','dates'])$(k).ariaLabel=T('annual')
 $('scenes').ariaLabel=T('selectDay')
 const parts=[T('sample'),T(s.buds>.1?'buds':s.leaves<.1?'bare':s.gold>.17?'golden':'green')]
 for(const [title,facility,running] of [['rink',s.ice,s.skating],['market',s.shops,s.trading]]){
   if(facility.phase==='off')continue
   const key=facility.phase==='open'?(running?'operating':'closed'):facility.phase
   parts.push(T(title)+' '+T(key)+(title==='market'?' '+s.stalls+'/36':''))
 }
 if(s.event)parts.push(T(s.event.kind)+' · '+T(s.event.phase))
 if(s.lawn==='restore')parts.push(T('restoreLawn')+' '+Math.floor(s.grass*100)+'%')
 if(s.lawn==='free')parts.push(T('ordinary'))
 $('phases').textContent=parts.join('  ·  ')
}
function openYear(i,m,view){
 if(!annual)summerDate=day.date
 season='summer';annual=true;time.end=1439;yearPlay=false
 previous=0;time.seek(m);time.playing=true
 setDate(i);calendar=parkYear.at(i,m)
 choose(view)
}
function leaveYear(){
 if(!annual)return
 annual=false;calendar=null;yearPlay=false;time.end=parkLife.end
 time.seek(time.minute);day=parkSun.day(summerDate);animate.setDay(day)
}
function bookmark(k){
 const [,date,minute]=parkYear.examples.find(row=>row[0]===k)
 openYear(parkYear.index(date),minute,['movie','admit','exit','setupDay','concert'].includes(k)?'event':
   ['autumn','spring'].includes(k)?'tree':k==='glide'?'glide':'ice')
}
const lensWidth=2*Math.tan(Math.PI*7/180)
function clockUI(){
 const minute=Math.floor(time.minute)
 const stamp=String(Math.floor(minute/60)).padStart(2,'0')+':'+String(minute%60).padStart(2,'0')
 $('scrub').max=time.end
 if($('hour').textContent!==stamp){$('hour').textContent=stamp;$('scrub').value=minute}
 const light=day.position(minute)
 if(annual)calendar=parkYear.at(yearIndex,time.minute)
 yearUI()
 $('calendar').hidden=annual||season!=='summer'
 if(document.activeElement!==$('day'))$('day').value=day.date
 $('solar').textContent=new Date(day.date).toLocaleDateString(en?'en-US':'zh-CN',{weekday:'long',timeZone:'UTC'})+' · '+T('bearings')+' '+light.azimuth.toFixed(1)+'° / '+light.altitude.toFixed(1)+'°'
 $('solar').hidden=season!=='summer'
 $('speed').textContent=time.speed+'×'
 $('speed').title=T('rate')
 $('scrub').ariaLabel=T(annual?'annualTime':'clock')
 $('scrub').setAttribute('aria-valuetext',stamp)
 $('play').textContent=T(time.playing?'pause':'play')
 $('timeline').hidden=season==='winter'
 $('speed').hidden=time.minute>=time.end
 $('again').hidden=time.minute<time.end
 $('lens').textContent=T(perspective?'lens':'flat')
 $('lens').title=T('projection')
 $('lens').disabled=preset==='Plan'
}
let en=false,season='summer',preset='Operations',work=null
const T=k=>words[k][+en]
const canvas=$('world'),gl=canvas.getContext('webgl2',{antialias:true,alpha:false,preserveDrawingBuffer:true})
const rad=Math.PI/180,limit=(n,a,b)=>Math.max(a,Math.min(b,n))
let cam,raf=0,dirty=true,shadowTex,depthPass,program,depthProgram,depthSize=2048
const hasMap=typeof districtMap!=='undefined'&&typeof createDistrict==='function'
const cityViews={Midtown:[31,0,23,69,44,504],South:[37,-82,6,112,41,92],North:[-8,95,10,252,32,171],Sixth:[-98,89,4,322,28,83],Fifth:[174,5,10,343,29,159]}
const northViews={NorthMeal:[15,38.45,.78,256,26,5.85],Cafe:[13,30.85,.75,231,28,6.5],Planes:[15,38.5,1.1,257,33,17]}
const extraViews={...seasonalViews,...northViews,Lunch:[15,38.5,.87,256,30,8.6],Lawn:[35,-12,1.4,123,20,44],...cityViews}
const special=['Aerial','Plan',...Object.keys(extraViews)]
const meshes=[],opt={sky:hasMap,cut:true,cast:hasMap,transit:true,leaves:true,figures:true,seats:true,shade:true,boards:true,shops:true,queue:true,watch:true,route:false,outline:false}
const buttons=['Operations','Grove','Terrace','Market','Aerial','Plan']
function ui(){
 clockUI()
 document.documentElement.lang=en?'en':'zh-CN'
 document.querySelectorAll('[data-i]').forEach(b=>b.textContent=T(b.dataset.i))
 for(const k of ['home','in','out','reveal'])$(k).title=$(k).ariaLabel=T(k)
 $('lang').textContent=en?'中文':'EN'
 for(const k of [...buttons,'summer','annual','winter'])$(k).setAttribute('aria-pressed',String(k===(annual?'annual':season)||k===preset))
 $('restore').hidden=!special.includes(preset)
 $('district').hidden=!hasMap
 $('district').value=extraViews[preset]?preset:''
 $('district').ariaLabel=T('neighborhood')
 $('layers').replaceChildren()
 for(const k of Object.keys(opt)){
  if(!hasMap&&['cut','cast','transit'].includes(k))continue
  if(['boards','shops','watch','queue','route'].includes(k)&&season==='summer'&&!annual)continue
  if(k==='leaves'&&season==='winter')continue
  const label=document.createElement('label'),input=document.createElement('input')
  input.id=k;input.type='checkbox';input.checked=opt[k]
  input.onchange=()=>{opt[k]=input.checked;dirty=true;hint();redraw()}
  label.append(input,T(k));$('layers').append(label)
 }
 hint()
}
function hint(){
 $('hint').textContent=T(!hasMap?'fallback':opt.outline?'check':cityViews[preset]?'surroundings':preset==='Aerial'?'view':season==='winter'&&opt.queue&&opt.figures&&opt.shops?'peak':'normal')
}
function choose(k,back=false){
 if(special.includes(k)&&!special.includes(preset)&&cam)work={cam:[...cam],preset,perspective,options:{...opt},panel:$('panel').open}
 if(back&&work){cam=[...work.cam];preset=work.preset;perspective=work.perspective;Object.assign(opt,work.options);$('panel').open=work.panel}
 else{
  if(special.includes(k))$('panel').open=false
  else if(special.includes(preset)&&work)$('panel').open=work.panel
  perspective=!!seasonalViews[k]||!!northViews[k]||['Lunch','Lawn','Grove','Terrace'].includes(k)
  preset=k;cam=[...(extraViews[k]||parkData.cameras[k])]
  const aspect=canvas.clientWidth/canvas.clientHeight
  if(seasonalViews[k]||northViews[k])cam[5]*=Math.max(1,aspect/1.8)
  else if(special.includes(k)&&!['Lawn','Lunch'].includes(k))cam[5]*=Math.max(1,aspect/1.65)
  else if(aspect<1)cam[5]*=.8
  opt.sky=hasMap?k!=='Plan':k==='Aerial'
  opt.outline=k==='Plan'
  opt.route=false
 }
 dirty=true;ui();redraw()
}
function switchSeason(k){
 if(k==='annual'){if(!annual)bookmark('autumn');return}
 leaveYear();previous=0;season=k;dirty=true;ui();redraw()
}
function visible(n){
 const s=calendar,e=s?.event
 if(n==='Summer.Picnic'||n==='Summer.PicnicDetail')return season==='summer'&&opt.figures&&(!s||s.picnic)
 if(n==='Summer.Fallen')return s&&s.litter>0&&opt.leaves
 if(n==='Summer.Podium')return e&&e.built>0
 if(n==='Summer.Truss')return e&&e.built>=.26
 if(n==='Summer.Sound')return e&&e.built>=.54
 if(n==='Summer.Screen')return e?.kind==='movie'&&e.built>=.78
 if(n==='Summer.Canopy')return e?.kind==='concert'&&e.built>=.78
 if(n==='Summer.Performers')return e?.kind==='concert'&&e.phase==='live'&&opt.figures
 if(n.startsWith('Summer.Row'))return e&&opt.figures&&Number(n.slice(10))<Math.round(e.audience*10)
 if(s){
   if(n==='Winter.Deck')return s.lawn==='deck'
   if(n==='Summer.Lawn')return s.lawn!=='deck'
   if(n==='Winter.Ice')return s.ice.built>=.28
   if(n==='Winter.Boards')return s.ice.built>=.58&&opt.boards
   if(n==='Winter.Shops')return s.stalls>0&&opt.shops
   if(n==='Winter.Queue')return s.trading&&opt.queue&&opt.shops&&opt.figures
   if(n==='Winter.Watch')return s.skating&&opt.watch&&opt.figures
   if(n==='Winter.Skaters')return s.skating&&opt.figures
   if(n==='Guide.Route')return s.lawn==='deck'&&opt.route
   if(n==='Summer.Beds'&&s.leaves<.15)return false
   if(n==='Summer.Shade')return s.leaves>.4&&s.lawn!=='deck'
   if(n==='Summer.Foliage'||n==='District.Leaves')return s.leaves>0&&opt.leaves
 }
 if(season==='summer'&&['Trunks','Visitors','Summer.People','Summer.Crowns'].includes(n))return false
 if(n==='Summer.Glow'||n==='Summer.Lights')return season==='summer'&&time.minute>1135+day.duskShift
 if(guestMeshes.has(n)||n==='Summer.Footprints')return season==='summer'&&opt.figures
 if(n==='Tables'||n==='Seats')return season==='winter'&&opt.seats
 if(n==='Summer.Tables'||n==='Summer.Rims'||n==='Summer.Hinges'||n==='Summer.FixedTrim'||n==='Summer.Seats'||n==='Summer.FixedSeats'||n==='Summer.SeatContact')return season==='summer'&&opt.seats
 if(n==='Summer.Foliage')return season==='summer'&&opt.leaves
 if(n.startsWith('District.B'))return opt.sky
 if(n==='District.Transit')return opt.transit
 if(n==='District.Leaves')return season==='summer'&&opt.leaves
 if(n==='District.Walkers')return opt.figures
 if(n.startsWith('Summer.')&&season!=='summer'||n.startsWith('Winter.')&&season!=='winter')return false
 if(['Winter.Queue','Winter.Watch','Winter.Skaters','Summer.People','Visitors','Summer.Picnic'].includes(n)&&!opt.figures)return false
 if(n==='Carried'||n==='Summer.Chair')return opt.figures&&opt.seats&&((n==='Carried')===(season==='winter'))
 if(['Tables','Seats','Summer.Shade'].includes(n)&&!opt.seats)return false
 if(n==='Guide.Route')return season==='winter'&&opt.route
 if(n==='Guide.Published'||n==='Guide.Outline')return opt.outline
 const flag={'Skyline':'sky','Summer.Crowns':'leaves','Winter.Queue':'queue','Winter.Watch':'watch','Winter.Boards':'boards','Winter.Shops':'shops'}[n]
 return !flag||opt[flag]
}
function shader(type,src){
 const s=gl.createShader(type);gl.shaderSource(s,'#version 300 es\nprecision highp float;\n'+src);gl.compileShader(s)
 if(!gl.getShaderParameter(s,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(s))
 return s
}
function link(v,f){
 const p=gl.createProgram();gl.attachShader(p,shader(gl.VERTEX_SHADER,v));gl.attachShader(p,shader(gl.FRAGMENT_SHADER,f));gl.linkProgram(p)
 if(!gl.getProgramParameter(p,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(p))
 return p
}
const vert=`
layout(location=0) in vec3 xyz;
layout(location=1) in vec4 col;
layout(location=2) in vec3 detail;
layout(location=3) in vec2 rig;
layout(location=4) in vec3 crownNormal;
uniform vec3 lightDir;
uniform mat4 mvp;
uniform highp sampler2D poses;
uniform float breeze,iceFlow;
uniform vec4 phenology;
flat out float groupId;
uniform float lightPass;
flat out float material;
out vec3 pos,paint,smoothN;
out vec2 leafUV;
void main(){
  pos=xyz;paint=col.rgb;material=round(col.a*255.);
  smoothN=detail;leafUV=vec2(.5);
  groupId=detail.z;
  if(iceFlow>.5){
    int i=int(detail.z)*2;
    ivec2 size=textureSize(poses,0);
    ivec2 uv=ivec2(i%size.x,size.y-int(iceFlow)+i/size.x);
    vec4 p=texelFetch(poses,uv,0);
    vec2 stride=texelFetch(poses,uv+ivec2(1,0),0).xy;
    float head=smoothstep(.25,1.63,xyz.z);
    vec2 local=detail.xy+vec2(.116*stride.x,.097*stride.y)*head;
    // Transfer weight over the supporting foot and extend the other skate.
    float side=(gl_VertexID%138)<88?-1.:1.;
    local+=vec2(side*.106,-.155)*max(0.,-stride.x*side)*(1.-smoothstep(.28,1.,xyz.z));
    pos.xy=p.xy+mat2(p.z,p.w,-p.w,p.z)*local;
    pos.z-=.016+.043*stride.y*head;
  }
  if(rig.x>0.){
    ivec2 uv=ivec2(int(rig.y)*3,int(rig.x)-1);
    vec4 x=texelFetch(poses,uv,0),y=texelFetch(poses,uv+ivec2(1,0),0),z=texelFetch(poses,uv+ivec2(2,0),0);
    mat3 r=transpose(mat3(x.xyz,y.xyz,z.xyz));
    pos=r*xyz+vec3(x.w,y.w,z.w);
    smoothN=r*detail;
  }
  if(material==17.){
    if(pos.z < -5.){gl_Position=vec4(0.,0.,2.,1.);return;}
    pos.z=detail.z+.013;leafUV=detail.xy;
  }
  if(material>=12.&&material<=16.){
    if(material<=14.){
      float leafSeed=fract(sin(dot(xyz,vec3(6.03,19.31,7.4)))*2793.);
      if((material==12.&&leafSeed>phenology.y)||(material==14.&&phenology.y<.57)){
        gl_Position=vec4(0.,0.,2.,1.);return;
      }
      float tint=sin(xyz.x*.68+xyz.y*.51)*.23+.12*leafSeed;
      float fall=smoothstep(.01,.98,phenology.x*(.90+tint));
      if(material!=12.)fall*=.32;
      vec3 ochre=mix(vec3(.74,.29,.052),vec3(1.,.73,.133),clamp(.51+tint+leafSeed*.22,0.,1.));
      paint=mix(paint,ochre*(.69+.44*paint.g),fall);
      paint=mix(paint,vec3(.63,.78,.26),phenology.z*.45);
      if(material==13.)paint=mix(vec3(.34,.37,.21),paint,phenology.y);
    }
    // Clusters remain attached to their branches. The light pass uses its own basis.
    vec3 right=normalize(vec3(mvp[0].x,mvp[1].x,mvp[2].x));
    vec3 up=normalize(vec3(mvp[0].y,mvp[1].y,mvp[2].y));
    float angle=material>=15.?0.:detail.z;
    float c=cos(angle),s=sin(angle);
    if(material==12.){
      // The billboard can turn with the camera, its branch normal cannot.
      float sunward=max(0.,dot(crownNormal,lightDir));
      paint+=vec3(.246,.205,.053)*sunward;
      float gust=sin(.79*breeze+xyz.x*.37+xyz.y*.22);
      pos.x+=.062*gust+.024*sin(2.29*breeze+xyz.z*2.7+xyz.x);
      pos.z+=.031*gust;
    }
    vec2 xy=mat2(c,s,-s,c)*detail.xy;
    pos+=(right*xy.x+up*xy.y)*(material==12.?1.-lightPass*.66:1.);
    leafUV=sign(detail.xy)*.5+.5;
  }
  gl_Position=mvp*vec4(pos,1.);
}`
const depthFrag=`
flat in float material;
in vec2 leafUV;
uniform sampler2D spray;
void main(){
 if(material>=12.&&material<=14.&&texture(spray,leafUV).a<.72)discard;
}`
const frag=`
precision highp sampler2DShadow;
flat in float material;
in vec3 pos,paint;
in vec3 smoothN;
in vec2 leafUV;
flat in float groupId;
uniform sampler2D spray,grain,contactMap,pools;
uniform vec4 evening;
uniform vec3 lamps;
uniform float blankets;
float gold,dusk,night,daylight;
vec3 windowLight=vec3(0.);
float poolAt(vec3 point){
  if(max(abs(point.x),abs(point.y))>101.)return 0.;
  vec3 lightPools=texture(pools,point.xy/204.8+.5).rgb;
  if(blankets<.5&&abs(point.x-2.)<44.&&abs(point.y)<27.)lightPools.b=0.;
  return dot(lightPools,lamps*vec3(1.,1.,.72))*(1.-smoothstep(2.7,8.,point.z));
}
uniform float opacity,surface,people,seatsOn,shadowSpan;
uniform vec4 phenology;
uniform vec2 show;
uniform vec3 eye;
uniform vec2 viewport;
uniform mat4 sun;
uniform sampler2DShadow depth;
uniform float texel,shade,winter,guide,atlasScale;
uniform vec3 lightDir;
out vec4 outputColor;
// Each material uses a distinct repeated bay. Filter at distance to suppress moiré.
vec3 facade(vec3 color,vec3 n){
 float style=material;
 if(style<.5||style>6.5||abs(n.z)>.93)return color;
 bool curtain=style==2.||style==4.;
 bool hotel=style==3.;
 bool podium=pos.z<4.8;
 float bay=podium?2.16:style==4.?3.12:style==6.?3.65:curtain?1.67:hotel?2.12:2.89;
 float floorH=podium?5.2:curtain?3.96:3.48;
 float across=abs(n.x)>abs(n.y)?pos.y:pos.x;
 vec2 p=vec2(across/bay,(pos.z+(podium?.4:-4.8))/floorH);
 vec2 q=fract(p);
 vec2 blur=max(.006*vec2(1.),fwidth(p)*.59);
 vec2 border=vec2(podium?.08:style==4.?.13:style==6.?.102:curtain?.035:hotel?.19:.208,
                  podium?.103:style==4.?.104:curtain?.052:style==6.?.106:.18);
 vec2 k=smoothstep(border-blur,border+blur,min(q,1.-q));
 float win=k.x*k.y;
 float h=fract(sin(dot(floor(p),vec2(17.1,91.71)))*1435.2);
 float sky=clamp(pos.z*.006+.15,0.,1.);
 vec3 pane=mix(vec3(.232,.334,.377),vec3(.68,.81,.86),sky);
 if(curtain){
   pane=mix(pane,color,.25);
   float reflection=smoothstep(-.05,.07,sin(across*.21+pos.z*.058)+.63*sin(across*.103));
   pane+=vec3(.06,.074,.073)*reflection;
 }
 if(hotel)pane*=.78;
 if(style==4.)pane*=.68;
 pane+=vec3(.114,.096,.079)*(h-.38);
 if(podium&&h>.46)pane=mix(pane,vec3(.97,.73,.43),.74);
 if(q.y>.73)pane*=.82;
 if(!curtain&&abs(q.x-.5)<.022)pane*=1.24;
 if(style==5.&&abs(q.x-.5)<.28)color*=.86;
 float litRoom=smoothstep(.55,.74,h+.21*float(podium)+.08*float(hotel));
 windowLight=mix(vec3(1.,.56,.24),vec3(1.,.87,.63),fract(h*5.))*litRoom*win*dusk*.84;
 vec3 result=mix(color,pane,win);
 return mix(result,mix(color,pane,.54),smoothstep(.32,1.,max(blur.x,blur.y)));
}
float noise2(vec2 coord){
 return texture(grain,coord/256.).r-.5;
}
vec3 summerPaint(vec3 n,float diffuse,float vis,float canopy){
 vec3 base=facade(paint,n);
 float steep=1.-max(0.,n.z);
 vec2 p=pos.xy;
 float ao=1.;
 if(abs(pos.x)<101.&&abs(pos.y)<101.&&pos.z<1.12){
    vec3 occlusion=texture(contactMap,p/204.8+.5).rgb;
    float occupancy=(blankets<.5&&abs(p.x-2.)<44.&&abs(p.y)<27.)?0.:people;
    ao=occlusion.r*mix(1.,occlusion.g,occupancy)*mix(1.,occlusion.b,seatsOn);
    ao=mix(.34+.66*ao,1.,smoothstep(.12,.86,pos.z));
 }
 if(surface==1.&&n.z>.85){
    float fleck=noise2(p*15.);
    float patchiness=.10*noise2(p*.43)+.055*noise2(p*2.16)+.055*fleck;
    float edgeDistance=min(27.52-abs(p.y-.72),45.-abs(p.x-1.));
    float border=1.-smoothstep(-.30,4.5,edgeDistance);
    float mow=.009*cos(p.x*1.31);
    base=mix(vec3(.435,.638,.166),vec3(.522,.647,.182),border)+patchiness+mow;
    base+=vec3(.083,.07,.054)*smoothstep(.32,.46,fleck);
    base=mix(base,vec3(.68,.53,.24)+patchiness,.43*phenology.x);
    base=mix(vec3(.47,.364,.217)+patchiness,base,smoothstep(.0,1.,phenology.w+noise2(p*.42)*phenology.w*(1.-phenology.w)));
    base*=.947+.065*smoothstep(-18.,30.,p.x);
 }else if(surface==2.&&n.z>.86&&!(pos.x>46.1&&pos.x<53.1&&abs(pos.y)<25.)){
    vec2 tile=p/vec2(1.17,.82);
    tile.x+=.5*mod(floor(tile.y),2.);
    vec2 line=min(fract(tile),1.-fract(tile));
    vec2 w=max(vec2(.001),fwidth(p)/vec2(1.17,.82));
    vec2 joint=1.-smoothstep(vec2(.004),vec2(.013)+.5*w,line);
    base=vec3(.778,.724,.653)+.065*noise2(floor(tile)+.5)+.03*noise2(p*12.);
    base*=1.-max(joint.x,joint.y)*.19/(1.+24.*w.x);
    float plot=1.-smoothstep(8.,10.,max(abs(p.x-15.),abs(p.y-38.5)));
    if(plot>0.){
      float chip=noise2(p*59.);
      float sand=noise2(p*133.);
      float mottling=noise2(p*3.8)+.4*noise2(p*17.);
      float fleck=smoothstep(.23,.35,chip+.36*sand);
      float rim=1.-smoothstep(.012,.026+.012*chip,min(line.x,line.y));
      base+=plot*(vec3(.061,.053,.042)*mottling+.041*sand-.063*fleck+
        (rim-max(joint.x,joint.y))*.065);
    }
 }else if(surface==6.){
    vec2 bark=vec2(pos.x+pos.y,pos.z);
    base*=.9+.19*noise2(bark*vec2(14.,3.))+.11*noise2(bark*vec2(3.,1.));
    base+=vec3(.11,.12,.068)*smoothstep(.08,.31,noise2(p*9.+pos.z*3.));
    // London plane study: pale, flaking islands over grey-olive bark.
    if(abs(p.x-15.)<10. && abs(p.y-38.5)<10. && pos.z<7.){
      vec2 uv=mat2(.86,-.51,.51,.86)*p;
      uv+=vec2(.46,.73)*pos.z;
      float grainy=noise2(uv*28.);
      float mottling=noise2(uv*4.)+.49*noise2(uv*11.)+.22*grainy;
      vec3 shell=mix(vec3(.39,.34,.257),vec3(.61,.59,.408),smoothstep(-.14,-.084,mottling));
      shell=mix(shell,vec3(.81,.754,.58),smoothstep(.133,.18,mottling));
      base=mix(base,shell+grainy*.083,.86*smoothstep(.2,1.05,pos.z)*(1.-smoothstep(3.15,6.9,pos.z)));
    }
 }else if(surface==3.&&pos.z<.36){
    base=vec3(.34,.49,.205)+.10*noise2(p*6.);
 }else if(surface==4.){
    base*=.9+.12*noise2(p*.93);
 }else if(surface==5.&&n.z>.85){
    base*=.805+.028*noise2(p*7.);
 }
 float bounced=max(0.,dot(n,vec3(.64,.42,.44)));
 vec3 sky=vec3(.556,.60,.71)*(.78+.22*max(0.,n.z))+vec3(.105,.082,.046)*bounced;
 vec3 key=vec3(.86,.666,.375)*pow(diffuse,.80)*vis;
 sky=mix(sky,vec3(.49,.455,.62),gold*.7);
 sky=mix(sky,vec3(.345,.365,.59),dusk);
 sky=mix(sky,vec3(.205,.285,.48),night);
 // Leaf-filtered skylight lifts the cool midtones without erasing contact shade.
 sky+=vec3(.050,.086,.044)*canopy*daylight;
 key=mix(key,vec3(1.46,.609,.184)*vis*pow(diffuse,.62),gold);
 vec3 lit=base*(sky+key*daylight);
 lit+=vec3(.066,.049,.09)*dusk+vec3(.019,.025,.064)*night;
 float pool=lamps.x>0.?poolAt(pos)*.82:0.;
 lit+=(base+vec3(.18,.115,.045))*vec3(1.07,.623,.238)*pool*(.81+.19*n.z);
 lit+=windowLight;
 if(material==18.||material==19.){
    float steel=float(material==18.);
    vec3 halfVec=normalize(eye+lightDir);
    float sheen=pow(max(dot(halfVec,n),0.),mix(12.,42.,steel));
    lit+=daylight*(vec3(.067,.12,.085)*(.6+.4*n.z)+
      vis*sheen*mix(.06,.31,steel)*vec3(1.,.94,.81));
 }
 if(surface==12.)lit=mix(lit,lit*vec3(1.84,.74,.3),phenology.x*.9);
 if(surface==10.){
    float film=sin(p.x*.9+p.y*.43)*.016+noise2(p*.71)*.049;
    lit+=vec3(.14,.228,.29)+film;
 }
 if(surface==11.&&pos.z>2.6){
    lit=mix(lit,vec3(.76,.79,.83),.54);
 }
 if(surface==11.&&paint.r>.8&&paint.b<.92&&pos.z<2.55){
    float bars=step(.08,fract(pos.x*1.25))*step(.05,fract(pos.z*1.3));
    lit+=vec3(.51,.239,.067)*bars*(.42+.58*lamps.z);
 }
 if(show.x>.5){
   float flood=1.-smoothstep(0.,24.,length((p-vec2(-27.,0.))*vec2(.8,1.1)));
   lit+=flood*(base+.21)*(show.x>1.5?vec3(.21,.29,.39):vec3(.52,.247,.102));
 }
 if(surface==7.&&pos.z>3.12&&paint.r>.91)lit=mix(lit,vec3(1.,.92,.66),lamps.y);
 if(surface==8.)lit+=vec3(.45,.234,.09)*lamps.x;
 if(surface==9.)lit+=vec3(.09,.33,.42)*dusk;
 if(surface==6.)lit+=daylight*vec3(.071,.043,.016)*bounced;
 lit+=daylight*vec3(.062,.033,.009)*vis*diffuse;
 lit*=ao;
 // Shoulder roll-off keeps pale paving, umbrellas and shirts from clipping.
 vec3 high=max(lit-vec3(.78),vec3(0.));
 lit=lit-high+high/(1.+high*4.3);
 if(surface==1.)lit=mix(lit,lit*vec3(.73,.89,1.02),daylight*(1.-vis));
 // Soft atmospheric wash and warm reflected light on west-facing outlines.
 float rim=pow(1.-clamp(dot(n,eye),0.,1.),3.);
 lit+=rim*mix(vec3(.14,.10,.036),vec3(.29,.13,.037),gold)*daylight*vis*(.4+diffuse);
 lit+=rim*vec3(.055,.067,.114)*dusk*max(0.,.5+n.z);
 if(surface==1.)lit=mix(lit,lit*vec3(.73,.9,1.28)+vec3(.01,.02,.04),dusk);
 return lit;
}
void main(){
 gold=evening.x;dusk=evening.y;night=evening.z;daylight=evening.w;
 if(material==21.){
   // Original silent moonrise over water, projected onto the west screen.
   vec2 q=vec2(pos.y,pos.z-1.85);
   vec3 ink=mix(vec3(.99,.50,.25),vec3(.085,.143,.312),q.y/7.23);
   float moon=length(q-vec2(-2.4,4.5+.17*sin(show.y*.39)));
   ink=mix(ink,vec3(1.,.91,.64),1.-smoothstep(1.34,1.37,moon));
   if(q.y<2.35+.61*sin(q.x*.82)+.28*cos(q.x*1.74))ink=vec3(.156,.25,.344);
   if(q.y<1.6){
     float ripples=sin(q.y*45.+show.y*1.6+sin(q.x*2.+show.y));
     ink=mix(vec3(.142,.39,.55),vec3(1.,.77,.45),smoothstep(.61,.89,ripples)*exp(-abs(q.x+2.4)*.48));
   }
   outputColor=vec4(show.x>1.5?ink:vec3(.78,.77,.69),1.);return;
 }
 if(material==22.){
   outputColor=vec4(paint*(show.x>.5?1.33:.55),1.);return;
 }
 if(material==17.){
   float r=dot(leafUV,leafUV);
   outputColor=vec4(paint,.56*exp(-4.*r)+.19*exp(-15.*r));
   return;
 }
 if(material==15.||material==16.){
   float r=length(leafUV*2.-1.);
   float power=groupId<.5?lamps.x:groupId<1.5?lamps.y:lamps.z;
   if(groupId>2.5)power*=people*blankets;
   if(r>1.||power<.001)discard;
   if(material==15.)outputColor=vec4(mix(vec3(.72,.6,.43),vec3(1.,.965,.77),power),1.);
   else outputColor=vec4(paint,power*(.35*exp(-5.*r*r)+.53*exp(-33.*r*r))*(1.-r));
   return;
 }
 if(guide>0.){
   outputColor=guide>1.5?vec4(.99,.49,.43,1.):vec4(.87,.31,.055,1.);
   return;
 }
 if(material>=12.&&material<=14.){
   vec4 leaf=texture(spray,leafUV);
   if(leaf.a<.45)discard;
   float edge=clamp(leaf.r*1.6-.49,0.,1.);
   float v=1.;
   if(material==12.){
     // The light on each tuft follows its branch and stays stable through an orbit.
     v=smoothstep(4.1,12.2,pos.z)*.66+paint.r*.31;
   }else if(shade>.5){
     vec3 st=(sun*vec4(pos,1.)).xyz*.5+.5;
     v=texture(depth,vec3(st.xy*atlasScale,st.z-.00027));
   }
   vec3 tint=mix(vec3(.46,.63,.65),vec3(1.22,1.09,.73),v);
   vec3 value=paint*tint*(.78+.56*edge);
   if(material==14.)value=paint*(.66+.31*v)*(.86+.25*edge);
   else value+=vec3(.13,.092,.016)*pow(edge,3.)*(.28+.72*v);
   value*=mix(vec3(1.),vec3(1.23,.814,.61),gold);
   float poolsBelow=poolAt(vec3(pos.xy,pos.z*.51));
   value=mix(value,value*vec3(.18,.31,.63)+vec3(.035,.049,.117),dusk);
   value*=1.-.23*night;
   value+=poolsBelow*(paint+.09)*vec3(.83,.446,.18)*mix(.84,.24,smoothstep(2.,10.,pos.z));
   outputColor=vec4(value,1.);
   return;
 }
 vec3 normal=normalize(cross(dFdx(pos),dFdy(pos)));
 if(material==11.)normal=normalize(smoothN);
 float diffuse=max(0.,dot(normal,lightDir));
 vec3 uv=(sun*vec4(pos,1.)).xyz*.5+.5;
 float vis=1.;
 float canopy=0.;
 if(shade>.5 && min(min(uv.x,uv.y),min(1.-uv.x,1.-uv.y))>.005){
   // Convert the metre-scale texel footprint into the 1840 m depth interval.
   float slope=sqrt(max(0.,1.-diffuse*diffuse))/max(.12,diffuse);
   float bias=(.012+shadowSpan*texel/atlasScale*(.25+1.48*slope))/1840.;
   vec2 d=vec2(texel*.48,0.);
   vec3 q=vec3(uv.xy*atlasScale,uv.z-bias);
   vis=.25*(texture(depth,q+d.xyy)+texture(depth,q-d.xyy)
            +texture(depth,q+d.yxy)+texture(depth,q-d.yxy));
   // Bracket intermediate blockers along the solar ray. Keep foot and
   // furniture shadows crisp and leave the distant skyline shadow alone.
   if(winter<.5 && pos.z<1.8 && normal.z>.6 && abs(pos.y)<54. && abs(pos.x)<96.){
     canopy=texture(depth,q-vec3(0.,0.,24./1840.))-texture(depth,q-vec3(0.,0.,2.3/1840.));
     if(canopy>.01){
       vec2 r=vec2(.039,.017)*atlasScale/shadowSpan;
       vec2 t=vec2(-r.y,r.x);
       float soft=.25*(texture(depth,q+vec3(r,0.))+texture(depth,q-vec3(r,0.))
                      +texture(depth,q+vec3(t,0.))+texture(depth,q-vec3(t,0.)));
       vis=mix(vis,soft,.48*canopy);
     }
   }
 }
 vec3 ambient=mix(vec3(.66,.705,.76),vec3(.69,.765,.85),winter);
 vec3 direct=mix(vec3(.51,.435,.30),vec3(.38,.335,.27),winter);
 vec3 result=facade(paint,normal)*(ambient*(.90+.10*normal.z)+direct*diffuse*vis);
 if(winter<.5){
   result=summerPaint(normal,diffuse,vis,canopy);
   vec2 q=gl_FragCoord.xy/viewport-.5;
   result+=daylight*vec3(.99,.61,.31)*(.056+.078*gold)*pow(max(0.,.52-q.x+q.y),2.);
   result*=1.032-.24*dot(q,q);
   result+=noise2(gl_FragCoord.xy)*.014;
 }
 result=mix(result,mix(vec3(.88,.88,.84),vec3(.09,.132,.24),dusk),smoothstep(121.,411.,length(pos.xy))*.47);
 outputColor=vec4(result,opacity);
}`
function matrix(c,aspect,lens=false){
 const [x,y,z,a,e,w]=c,A=a*rad,E=e*rad
 const u=[-Math.sin(A),Math.cos(A),0],v=[-Math.cos(A)*Math.sin(E),-Math.sin(A)*Math.sin(E),Math.cos(E)]
 const d=[Math.cos(A)*Math.cos(E),Math.sin(A)*Math.cos(E),Math.sin(E)]
 const m=new Float32Array(16)
 for(const [j,axis,k] of [[0,u,2/w],[1,v,2*aspect/w],[2,d,-1/920]]){
   for(let i=0;i<3;i++)m[4*i+j]=axis[i]*k
   m[12+j]=-(axis[0]*x+axis[1]*y+axis[2]*z)*k
 }
 m[15]=1
 // Preserve target-plane scale. Use a linear clip-z numerator for depth precision.
 if(lens){
   const distance=w/lens
   for(let i=0;i<4;i++)m[4*i+3]+=m[4*i+2]*920/distance
   const near=Math.min(.56*distance,Math.max(1.4,.15*distance))
   const far=distance+1150
   const k=(far+near)/(far-near),b=2*far*near/(far-near)/distance
   for(let i=0;i<4;i++)m[4*i+2]=m[4*i+3]*k
   m[14]-=b
 }
 return {m,d}
}
async function upload([name,n,count,b64],anchors){
 const bytes=Uint8Array.from(atob(b64),a=>a.charCodeAt(0))
 const raw=await new Response(new Blob([bytes]).stream().pipeThrough(new DecompressionStream('deflate'))).arrayBuffer()
 if(raw.byteLength!==16*n+4*count)throw Error(name)
 const indices=new Uint32Array(raw,n*16,count)
 if(['Trunks','Visitors','Summer.People','Summer.Crowns','Planting','Seats','Tables','Summer.Picnic','Lighting','Summer.Shade','Carried'].includes(name)){
   anchors.set(name,{v:new Float32Array(raw,0,4*n),indices})
 }
 if(name==='Winter.Skaters'){
   const local=parkMotion.localSkaters(new Float32Array(raw,0,n*4))
   uploadMesh(name,new Uint8Array(raw,0,16*n),indices,null,local)
 }else if(!['Summer.People','Summer.Crowns'].includes(name))uploadMesh(name,new Uint8Array(raw,0,16*n),indices)
}
// Build contiguous ranges once. Reject whole plant clusters or individual
// moving rigs against the camera and sun frusta before doing vertex work.
function ranges(name,v,idx,rig){
 const moving=guestMeshes.has(name)
 if(!moving&&!['Summer.Branches','Summer.Foliage','Summer.Beds','District.Walkers','District.Leaves'].includes(name))return
 const groups=new Map(),pad=name==='Summer.Foliage'?5:1.8
 for(let i=0;i<idx.length;i+=3){
   const j=idx[i],a=moving?rig[2*j]:0
   const key=a||Math.floor(v[j*4]/9)*1024+Math.floor(v[j*4+1]/9)+500000
   let g=groups.get(key)
   if(!g){g={a,list:[],l:Infinity,r:-Infinity,b:Infinity,t:-Infinity,z:0};groups.set(key,g)}
   for(let n=i;n<i+3;n++){
     const k=idx[n]*4;g.list.push(idx[n])
     if(!a){
       g.l=Math.min(g.l,v[k]);g.r=Math.max(g.r,v[k])
       g.b=Math.min(g.b,v[k+1]);g.t=Math.max(g.t,v[k+1]);g.z=Math.max(g.z,v[k+2])
     }
   }
 }
 let offset=0
 return Array.from(groups.values(),g=>{
   const count=g.list.length,first=offset
   idx.set(g.list,offset);offset+=count
   return {first,count,id:g.a,x:(g.l+g.r)/2,y:(g.b+g.t)/2,z:g.z/2,
           w:(g.r-g.l)/2+pad,h:(g.t-g.b)/2+pad,d:g.z/2+pad}
 })
}
function outside(m,x,y,z,w,h,d){
   const clipW=m[3]*x+m[7]*y+m[11]*z+m[15]+Math.abs(m[3])*w+Math.abs(m[7])*h+Math.abs(m[11])*d
   return Math.abs(m[0]*x+m[4]*y+m[8]*z+m[12])>clipW+Math.abs(m[0])*w+Math.abs(m[4])*h+Math.abs(m[8])*d||
      Math.abs(m[1]*x+m[5]*y+m[9]*z+m[13])>clipW+Math.abs(m[1])*w+Math.abs(m[5])*h+Math.abs(m[9])*d
}
function drawRanges(m,groups,poses){
 let start=0,count=0
 function flush(){if(count)gl.drawElements(gl.TRIANGLES,count,gl.UNSIGNED_INT,4*start);count=0}
 for(const g of groups){
   let {x,y,z,w,h,d,id}=g
   if(id){
     const k=(id-1)*parkLife.stride*4
     x=poses[k+3];y=poses[k+7];z=poses[k+11]+.94;w=h=.85;d=1.17
   }
   if(outside(m,x,y,z,w,h,d)){flush();continue}
   if(!count)start=g.first
   count+=g.count
 }
 flush()
}
function uploadMesh(name,vertices,indices,bounds,detail,rig,crownNormals){
 const groups=ranges(name,vertices,indices,rig)
 // Derive conservative caster bounds from real vertices, including spires
 // and roof details. Display bounds are only for facade fading.
 let box
 if(!rig&&!groups){
   const v=new Float32Array(vertices.buffer,vertices.byteOffset,vertices.byteLength/4)
   let l=Infinity,r=-Infinity,b=Infinity,t=-Infinity,lo=Infinity,hi=-Infinity
   for(let i=0;i<v.length;i+=4){
     l=Math.min(l,v[i]);r=Math.max(r,v[i])
     b=Math.min(b,v[i+1]);t=Math.max(t,v[i+1])
     lo=Math.min(lo,v[i+2]);hi=Math.max(hi,v[i+2])
   }
   const pad=name==='Summer.Glow'?4:1
   box=[(l+r)/2,(b+t)/2,(hi+lo)/2,(r-l)/2+pad,(t-b)/2+pad,(hi-lo)/2+pad]
 }
 const vao=gl.createVertexArray();gl.bindVertexArray(vao)
 gl.bindBuffer(gl.ARRAY_BUFFER,gl.createBuffer());gl.bufferData(gl.ARRAY_BUFFER,vertices,gl.STATIC_DRAW)
 gl.enableVertexAttribArray(0);gl.vertexAttribPointer(0,3,gl.FLOAT,false,16,0)
 gl.enableVertexAttribArray(1);gl.vertexAttribPointer(1,4,gl.UNSIGNED_BYTE,true,16,12)
 if(detail){
    gl.bindBuffer(gl.ARRAY_BUFFER,gl.createBuffer());gl.bufferData(gl.ARRAY_BUFFER,detail,gl.STATIC_DRAW)
    gl.enableVertexAttribArray(2);gl.vertexAttribPointer(2,3,gl.FLOAT,false,12,0)
 }
 if(crownNormals){
   gl.bindBuffer(gl.ARRAY_BUFFER,gl.createBuffer());gl.bufferData(gl.ARRAY_BUFFER,crownNormals,gl.STATIC_DRAW)
   gl.enableVertexAttribArray(4);gl.vertexAttribPointer(4,3,gl.BYTE,true,4,0)
 }
 if(rig){
   gl.bindBuffer(gl.ARRAY_BUFFER,gl.createBuffer());gl.bufferData(gl.ARRAY_BUFFER,rig,gl.STATIC_DRAW)
   gl.enableVertexAttribArray(3);gl.vertexAttribPointer(3,2,gl.UNSIGNED_SHORT,false,4,0)
 }
 gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,gl.createBuffer());gl.bufferData(gl.ELEMENT_ARRAY_BUFFER,indices,gl.STATIC_DRAW)
 meshes.push({name,vao,count:indices.length,bounds,groups,box});gl.bindVertexArray(null)
}
function initShadows(){
 shadowTex=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,shadowTex)
 depthSize=Math.min(depthSize,gl.getParameter(gl.MAX_TEXTURE_SIZE))
 gl.texStorage2D(gl.TEXTURE_2D,1,gl.DEPTH_COMPONENT24,depthSize,depthSize)
 for(const [key,value] of [[gl.TEXTURE_MIN_FILTER,gl.LINEAR],[gl.TEXTURE_MAG_FILTER,gl.LINEAR],[gl.TEXTURE_COMPARE_MODE,gl.COMPARE_REF_TO_TEXTURE],[gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE],[gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE]])gl.texParameteri(gl.TEXTURE_2D,key,value)
 depthPass=gl.createFramebuffer();gl.bindFramebuffer(gl.FRAMEBUFFER,depthPass);gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.DEPTH_ATTACHMENT,gl.TEXTURE_2D,shadowTex,0)
 gl.drawBuffers([gl.NONE]);gl.readBuffer(gl.NONE)
 if(gl.checkFramebufferStatus(gl.FRAMEBUFFER)!==gl.FRAMEBUFFER_COMPLETE)throw Error('Depth framebuffer')
 gl.bindFramebuffer(gl.FRAMEBUFFER,null)
}
// Orthographic overlap with a protected rectangle around the working area.
// The camera only affects opacity, never geometry or the shadow pass.
function buildingAlpha(b,cam,aspect){
 const [x,y,z,yaw,pitch,width]=cam
 const a=yaw*rad,e=pitch*rad,cs=Math.cos(a),sn=Math.sin(a)
 const dx=b.x-x,dy=b.y-y
 const axis=dx*cs+dy*sn
 const extent=(Math.abs(cs)*b.w+Math.abs(sn)*b.d)*.5
 const side=Math.abs(dx*sn-dy*cs)-(Math.abs(sn)*b.w+Math.abs(cs)*b.d)*.5
 const near=axis-extent,top=(b.h-z)*Math.cos(e)-near*Math.sin(e)
 const height=width/aspect
 const smooth=x=>{x=limit(x,0,1);return x*x*(3-2*x)}
 // Fade in metres to leave a broad visible perimeter in panoramas.
 // A distant facade sweeps across many metres in a small angular step.
 // Broaden the transition with distance, including on close inspection.
 const protect=Math.min(73,width*.43),pad=Math.max(Math.min(32,width*.23),Math.hypot(dx,dy)*.19)
 const front=smooth((near-1)/Math.max(8,Math.min(28,extent)))
 const overlap=smooth((protect+pad-side)/pad)
 const roofs=smooth((top+Math.min(61,height*.46)+pad*.36)/Math.max(pad*.78,Math.min(40,height*.27)))
 return 1-front*overlap*roofs
}
const surfaceTypes={'District.Leaves':12,'Summer.Lawn':1,Paving:2,Block:2,Planting:3,'District.Streets':4,EastTerrace:5,'Summer.Branches':6,Lighting:7,'Summer.Shade':8,Water:9}
// Ground layers receive shadows. Their stacked surfaces below grade
// cannot occlude other objects and need not fill the depth atlas.
const nonCasters=new Set(['Ground','Block','Paving','Summer.Lawn','District.Streets','Road','Sidewalk','RoadDetail'])
const cache=playbackCache(gl,link)
const guestMeshes=new Set(['Summer.Guests','Summer.Resting','Summer.Lunch','Summer.Distant'])
const liveMeshes=new Set(['Summer.Guests','Summer.Lunch','Summer.Distant','Summer.Footprints','Summer.Hinges','Summer.Seats','Summer.SeatContact','Summer.Chair'])
let movingView=false,settleTimer
function interaction(){
 movingView=true
 clearTimeout(settleTimer)
 settleTimer=setTimeout(()=>{movingView=false;redraw()},165)
}
function render(now){
 raf=0
 if(!program||!cam)return
 const summer=season==='summer'
 let poses
 if(summer){
   const minute=Math.floor(time.minute),done=time.minute>=time.end
   if(previous&&time.playing&&!movingView)cache.sample(now-previous)
   if(previous&&annual&&yearPlay){
     const dt=Math.min(.2,(now-previous)/1000)
     dayProgress+=dt*4
     time.elapsed+=dt
     if(dayProgress>=1){
       dayProgress--
       setDate((yearIndex+1)%parkYear.days)
       clockUI()
     }
   }else if(previous)time.advance((now-previous)/1000)
   if(minute!==Math.floor(time.minute)||done!==(time.minute>=time.end))clockUI()
   previous=now
   poses=animate(time.elapsed,time.minute,calendar)
 }
 const economy=summer&&time.playing&&cache.enabled
 const current=parkLife.sky(summer?time.minute:900,summer?day:parkSun.summer)
 const dpr=economy?Math.min(1,(movingView?512:800)/canvas.clientWidth):movingView?Math.min(1,880/canvas.clientWidth):Math.min(devicePixelRatio||1,1.7,summer&&time.playing?1920/canvas.clientWidth:Infinity)
 const w=Math.round(canvas.clientWidth*dpr),h=Math.round(canvas.clientHeight*dpr)
 if(!w||!h)return
 if(w!==canvas.width||h!==canvas.height){canvas.width=w;canvas.height=h}
 const cached=economy&&!annual&&!movingView&&!opt.outline&&!opt.route
 if(!cached||dirty)cache.invalidate()
 const base=cached?cache.prepare(w,h,[...cam,perspective,...Object.values(opt)].join(','),time.minute,current):null
 const light=base?.light||current
 const focus=cityViews[preset]
 const span=focus?Math.max(183,focus[5]*1.35):preset==='Aerial'?520:summer?Math.max(24,cam[5]*Math.max(1.86,1.45*h/w)):220
 const sun=matrix([summer?cam[0]:focus?focus[0]:10,summer?cam[1]:focus?focus[1]:0,0,summer?light.yaw:220,summer?light.altitude:31,span],1)
 const atlas=economy?depthSize/2:Math.min(depthSize,span<45?1024:span<116?1536:2048)
 const shadows=opt.shade&&light.sun>0
 function pass(p,m,live=false){
   gl.useProgram(p);gl.uniformMatrix4fv(gl.getUniformLocation(p,'mvp'),false,m)
   gl.uniform1i(gl.getUniformLocation(p,'poses'),4)
   gl.uniform1f(gl.getUniformLocation(p,'breeze'),time.elapsed)
   gl.uniform4f(gl.getUniformLocation(p,'phenology'),calendar?.gold||0,calendar?.leaves??1,calendar?.buds||0,calendar?.grass??1)
   const event=calendar?.event
   gl.uniform2f(gl.getUniformLocation(p,'show'),event?.phase==='live'?(event.kind==='movie'?2:1):0,time.elapsed)
   const lines=[]
   let glow
   const feet=[]
   const flow=gl.getUniformLocation(p,'iceFlow')
   const surface=gl.getUniformLocation(p,'surface'),opacity=gl.getUniformLocation(p,'opacity')
   const faded=[]
   gl.uniform1f(opacity,1)
   gl.uniform1i(gl.getUniformLocation(p,'spray'),1)
   gl.uniform1f(gl.getUniformLocation(p,'lightPass'),+(p===depthProgram))
   const a=cam[3]*rad,cos=Math.cos(a),sin=Math.sin(a)
   const distant=economy&&(p===depthProgram||1.7*w/cam[5]<40)
   for(const {name,vao,count,bounds,groups,box} of meshes){
     if(cached&&liveMeshes.has(name)!==live)continue
     if(name==='Summer.Distant'&&!distant||name==='Summer.Guests'&&distant)continue
     if(box&&outside(m,...box))continue
     if(p===depthProgram&&nonCasters.has(name))continue
     if(!visible(name)||p===depthProgram&&name.startsWith('Guide.'))continue
     if(name==='Summer.Footprints'||name==='Summer.SeatContact'){feet.push({vao,count});continue}
     if(name==='Summer.Glow'){glow={vao,count};continue}
     if(name==='Summer.Lights'&&p===depthProgram)continue
     if((bounds||name==='Skyline')&&p===depthProgram&&!opt.cast)continue
     if(bounds&&p!==depthProgram){
       const dx=bounds.x-cam[0],dy=bounds.y-cam[1]
       const side=Math.abs(dy*cos-dx*sin)-(Math.abs(sin)*bounds.w+Math.abs(cos)*bounds.d)/2
       if(!perspective&&side>cam[5]/2+3)continue
       if(opt.cut){
         const alpha=buildingAlpha(bounds,cam,w/h)
         if(alpha<.001)continue
         if(alpha<.999){faded.push({vao,count,alpha});continue}
       }
     }
     gl.uniform1f(flow,annual&&name==='Winter.Skaters'?Math.ceil(2*parkMotion.count/parkLife.stride):0)
     gl.uniform1f(surface,annual&&name==='Winter.Ice'?10:annual&&name==='Winter.Shops'?11:surfaceTypes[name]||0)
     if(preset==='Plan'&&cam[4]===90&&(name==='Guide.Outline'||name==='Guide.Published')){
       lines.push({name,vao,count})
       continue
     }
     gl.bindVertexArray(vao)
     if(groups)drawRanges(m,groups,poses)
     else if(annual&&name==='Winter.Shops')gl.drawElements(gl.TRIANGLES,count/36*calendar.stalls,gl.UNSIGNED_INT,0)
     else if(annual&&name==='Summer.Fallen')gl.drawElements(gl.TRIANGLES,6*Math.floor(count/6*calendar.litter),gl.UNSIGNED_INT,0)
     else gl.drawElements(gl.TRIANGLES,count,gl.UNSIGNED_INT,0)
   }
   gl.uniform1f(flow,0);gl.uniform1f(surface,0)
   // Resolve the nearest facade first to avoid seeing its rear wall through it.
   if(faded.length){
     gl.colorMask(false,false,false,false)
     for(const {vao,count} of faded){
       gl.bindVertexArray(vao);gl.drawElements(gl.TRIANGLES,count,gl.UNSIGNED_INT,0)
     }
     gl.colorMask(true,true,true,true);gl.depthFunc(gl.EQUAL)
     gl.enable(gl.BLEND);gl.blendFuncSeparate(gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA,gl.ONE,gl.ZERO)
     for(const {vao,count,alpha} of faded){
       gl.uniform1f(opacity,alpha)
       gl.bindVertexArray(vao);gl.drawElements(gl.TRIANGLES,count,gl.UNSIGNED_INT,0)
     }
     gl.disable(gl.BLEND);gl.depthFunc(gl.LEQUAL);gl.uniform1f(opacity,1)
   }
   if(feet.length&&p===program){
     gl.enable(gl.BLEND);gl.blendFunc(gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA);gl.depthMask(false)
     for(const f of feet){gl.bindVertexArray(f.vao);gl.drawElements(gl.TRIANGLES,f.count,gl.UNSIGNED_INT,0)}
     gl.depthMask(true);gl.disable(gl.BLEND)
   }
   if(glow){
     gl.enable(gl.BLEND);gl.blendFunc(gl.SRC_ALPHA,gl.ONE);gl.depthMask(false)
     gl.bindVertexArray(glow.vao);gl.drawElements(gl.TRIANGLES,glow.count,gl.UNSIGNED_INT,0)
     gl.depthMask(true);gl.disable(gl.BLEND)
   }
   // Measurement lines are annotations in a vertical plan, even under tree crowns.
   if(lines.length){
     gl.disable(gl.DEPTH_TEST)
     const guide=gl.getUniformLocation(p,'guide')
     for(const {name,vao,count} of lines){
       gl.uniform1f(guide,name==='Guide.Published'?2:1)
       gl.bindVertexArray(vao);gl.drawElements(gl.TRIANGLES,count,gl.UNSIGNED_INT,0)
     }
     gl.uniform1f(guide,0)
     gl.enable(gl.DEPTH_TEST)
   }
   gl.bindVertexArray(null)
 }
 function shadowPass(live){
   const origin=live?atlas:0
   gl.bindFramebuffer(gl.FRAMEBUFFER,depthPass);gl.viewport(origin,origin,atlas,atlas)
   gl.enable(gl.SCISSOR_TEST);gl.scissor(origin,origin,atlas,atlas);gl.clear(gl.DEPTH_BUFFER_BIT);gl.disable(gl.SCISSOR_TEST)
   pass(depthProgram,sun.m,live)
   gl.bindFramebuffer(gl.FRAMEBUFFER,null)
 }
 if((dirty||summer)&&shadows&&(!cached||base.refresh))shadowPass(false)
 if(cached&&shadows)shadowPass(true)
 dirty=false
 gl.clearColor(.91-.82*light.dusk,.895-.769*light.dusk,.858-.616*light.dusk,1)
 gl.viewport(0,0,w,h)
 gl.useProgram(program)
 const uniform=k=>gl.getUniformLocation(program,k)
 gl.uniformMatrix4fv(uniform('sun'),false,sun.m);gl.uniform3fv(uniform('lightDir'),sun.d);gl.uniform1f(uniform('texel'),1/depthSize);gl.uniform1f(uniform('shade'),+shadows);gl.uniform1f(uniform('winter'),+(season==='winter'))
 const view=matrix(cam,w/h,perspective?lensWidth:0)
 gl.uniform4f(uniform('evening'),light.gold,light.dusk,light.night,light.sun)
 const on=offset=>limit((light.lights-offset)*2.1,0,1)
 gl.uniform3f(uniform('lamps'),on(0),on(.22),on(.52))
 gl.uniform1i(uniform('pools'),5)
 gl.uniform2f(uniform('viewport'),w,h);gl.uniform3fv(uniform('eye'),view.d)
 gl.uniform1f(uniform('shadowSpan'),span);gl.uniform1f(uniform('atlasScale'),atlas/depthSize)
 gl.uniform1i(uniform('grain'),2);gl.uniform1i(uniform('contactMap'),3)
 gl.uniform1f(uniform('blankets'),+(!annual||calendar.picnic))
 gl.uniform1f(uniform('people'),+opt.figures);gl.uniform1f(uniform('seatsOn'),+opt.seats)
 if(!cached||base.refresh){
   if(cached)gl.bindFramebuffer(gl.FRAMEBUFFER,base.frame)
   gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT)
   pass(program,view.m)
 }
 if(cached){
   gl.bindFramebuffer(gl.FRAMEBUFFER,null)
   gl.clear(gl.DEPTH_BUFFER_BIT)
   cache.restore(view.m,sun.m,shadows?light.sun:0)
   pass(program,view.m,true)
 }
 if(summer&&(time.playing||yearPlay))redraw()
 const {occupied,empty}=parkLunch.counts(animate.lunch,time.minute)
 const tally=day.workday?T('lunchInfo')+' '+occupied+' / '+empty:T('weekend')
 const lunch=(preset==='Lunch'||preset==='NorthMeal')&&summer&&(!annual||calendar.office)&&opt.figures&&opt.seats?tally+' · ':''
 const label=lunch+T('width')+' '+cam[5].toFixed(1)+' m · '+Math.round(cam[4])+'°'
 if($('scale').textContent!==label)$('scale').textContent=label
}
function redraw(){if(!raf)raf=requestAnimationFrame(render)}
function pan(dx,dy,anchor=dy){
 const factor=perspective?Math.max(.26,1-anchor*lensWidth/(canvas.clientWidth*Math.tan(cam[4]*rad))):1
 const a=cam[3]*rad,k=cam[5]/canvas.clientWidth/factor
 const side=-dx*k,forward=dy*k/Math.sin(cam[4]*rad)
 cam[0]=limit(cam[0]-side*Math.sin(a)-forward*Math.cos(a),-260,325)
 cam[1]=limit(cam[1]+side*Math.cos(a)-forward*Math.sin(a),-210,210)
 redraw()
}
function zoom(f,x=canvas.clientWidth/2,y=canvas.clientHeight/2){
 const next=limit(cam[5]*f,preset==='Lunch'||northViews[preset]?4:6,Math.max(690,320*canvas.clientWidth/canvas.clientHeight)),r=1-next/cam[5]
 pan((canvas.clientWidth/2-x)*r,(canvas.clientHeight/2-y)*r,canvas.clientHeight/2-y);cam[5]=next;redraw()
}
function clean(){
 const value=document.body.classList.toggle('clean');$('reveal').hidden=!value
}
function bind(){
 $('day').onchange=e=>{
   const input=e.target
   if(!input.value||!input.validity.valid){input.value=day.date;return}
   day=parkSun.day(input.value)
   animate.setDay(day)
   previous=0;dirty=true;clockUI();redraw()
 }
 $('play').onclick=()=>{yearPlay=false;previous=0;time.playing=!time.playing;clockUI();redraw()}
 $('again').onclick=()=>{time.seek(parkLife.start);previous=0;clockUI();redraw()}
 $('scrub').oninput=e=>{yearPlay=false;dirty=true;time.seek(e.target.valueAsNumber);previous=0;clockUI();redraw()}
 $('speed').onclick=()=>{time.speed=({1:4,4:12,12:1})[time.speed];clockUI()}
 $('lens').onclick=()=>{perspective=!perspective;clockUI();redraw()}
 document.addEventListener('visibilitychange',()=>{previous=0;redraw()})
 $('district').onchange=e=>choose(e.target.value)
 buttons.forEach(k=>$(k).onclick=()=>choose(k))
 for(const [key] of [['selectDay'],...parkYear.examples]){
   const option=document.createElement('option')
   option.dataset.i=key;option.value=key;option.disabled=key==='selectDay'
   $('scenes').append(option)
 }
 $('scenes').value='selectDay'
 $('scenes').onchange=e=>{bookmark(e.target.value);e.target.value='selectDay'}
 function changeDate(i){yearPlay=false;previous=0;setDate(i);clockUI();redraw()}
 $('dates').oninput=e=>changeDate(e.target.valueAsNumber)
 $('localDate').onblur=e=>{e.target.value=day.date}
 $('localDate').onchange=e=>{
   if(!e.target.validity.valid||!e.target.value){e.target.value=day.date;return}
   changeDate(parkYear.index(e.target.value))
 }
 $('cycle').onclick=()=>{yearPlay=!yearPlay;dayProgress=0;time.playing=false;previous=0;clockUI();redraw()}
 for(const k of ['summer','annual','winter'])$(k).onclick=()=>switchSeason(k)
 $('restore').onclick=()=>choose('Operations',true)
 $('home').onclick=()=>choose(preset);$('in').onclick=()=>zoom(.75);$('out').onclick=()=>zoom(1.34)
 $('lang').onclick=()=>{en=!en;ui();redraw()}
 $('hide').onclick=$('reveal').onclick=clean
 if(innerWidth<980||innerHeight<700)$('panel').open=false
 let points=new Map(),moving=false
 canvas.onpointerdown=e=>{canvas.setPointerCapture(e.pointerId);points.set(e.pointerId,[e.clientX,e.clientY]);moving=e.button!==0||e.shiftKey}
 canvas.onpointermove=e=>{
  const prev=points.get(e.pointerId);if(!prev)return
  interaction()
  const dx=e.clientX-prev[0],dy=e.clientY-prev[1]
  points.set(e.pointerId,[e.clientX,e.clientY])
  if(points.size===2){
    const [x,y]=[...points.entries()].find(([id])=>id!==e.pointerId)[1]
    const factor=Math.hypot(prev[0]-x,prev[1]-y)/Math.max(1,Math.hypot(e.clientX-x,e.clientY-y))
    pan(dx/2,dy/2);zoom(factor,(x+e.clientX)/2,(y+e.clientY)/2)
  }else if(moving||e.shiftKey)pan(dx,dy)
  else{cam[3]-=dx*.31;cam[4]=limit(cam[4]+dy*.25,10,90);redraw()}
 }
 canvas.onlostpointercapture=canvas.onpointerup=canvas.onpointercancel=e=>points.delete(e.pointerId)
 canvas.oncontextmenu=e=>e.preventDefault()
 canvas.ondblclick=e=>pan(canvas.clientWidth/2-e.clientX,canvas.clientHeight/2-e.clientY)
 canvas.onwheel=e=>{e.preventDefault();interaction();zoom(Math.exp(limit(e.deltaY*.0011,-.65,.65)),e.clientX,e.clientY)}
 window.onkeydown=e=>{
   if(e.ctrlKey||e.altKey||e.metaKey)return
   if(e.code==='KeyP'&&!e.repeat&&preset!=='Plan')$('lens').click()
   if(e.code==='Space'&&!e.repeat&&season==='summer'&&(document.body.classList.contains('clean')||!e.target.matches('button,select,summary,input'))){e.preventDefault();$('play').click()}
   if(e.target.matches('input,select')&&e.key.startsWith('Arrow'))return
   if(e.code==='KeyH'||(e.key==='Escape'&&document.body.classList.contains('clean')))return clean()
   if(e.key==='Escape'&&!$('restore').hidden)$('restore').click()
   if(e.code==='KeyR')choose('Operations')
   if(e.key==='+'||e.key==='=')zoom(.82)
   if(e.key==='-')zoom(1.22)
   if(e.key.startsWith('Arrow')){e.preventDefault();pan(({ArrowLeft:40,ArrowRight:-40})[e.key]||0,({ArrowDown:-40,ArrowUp:40})[e.key]||0)}
 }
 window.onresize=redraw
}
function openView(){
 const [key,mode]=location.hash.slice(1).split('/')
 if(parkYear.examples.some(row=>row[0]===key)){
   bookmark(key)
   if(mode==='cycle'){yearPlay=true;dayProgress=0;time.playing=false;clockUI()}
   if(document.body.classList.contains('clean')!==(mode==='clean'||mode==='cycle'))clean()
   return
 }
 leaveYear()
 const study=new Map([
   ['#walk',[900,'flow']],
   ['#deck',[900,'promenade']],
   ['#north',[735,'NorthMeal']],
   ['#lift',[718,'Lunch',[15,38.55,.9,267,26,10.6]]],
   ['#reuse',[778,'Lunch',[16.5,38.65,.83,256,28,6.2]]],
   ['#cafe',[900,'Cafe']],
   ['#planes',[900,'Planes']]
 ]).get(location.hash)
 if(study){
   season='summer';previous=0;time.seek(study[0]);time.playing=true
   choose(study[1]);if(study[2])cam=study[2]
   if(!document.body.classList.contains('clean'))clean()
   return
 }
 const watch=location.hash==='#watch'
 const lunchStart=new Map([['#lunch',715],['#meal',735],['#carry',718]]).get(location.hash)
 if(lunchStart!==undefined){
   season='summer';previous=0;time.seek(lunchStart);choose('Lunch')
   if(location.hash==='#carry')cam[5]=14
 }
 else if(watch||location.hash==='#lawn')choose('Lawn')
 else if(!location.hash)choose('Operations',true)
 else return
 if(watch){
   season='summer';time.seek(900);time.playing=true;previous=0
   ui();redraw()
 }
 if(document.body.classList.contains('clean')!==watch)clean()
}
async function main(){
 if(!gl)throw Error('WebGL 2')
 gl.enable(gl.DEPTH_TEST);gl.depthFunc(gl.LEQUAL)
 const rgb=getComputedStyle(document.documentElement).getPropertyValue('--sky').trim().slice(1).match(/../g).map(x=>parseInt(x,16)/255)
 gl.clearColor(...rgb,1)
 program=link(vert,frag);depthProgram=link(vert,depthFrag);initShadows()
 const anchors=new Map()
 for(const part of parkData.meshes){
   if(hasMap&&['Ground','Skyline','Road','Sidewalk','Traffic','RoadDetail'].includes(part[0]))continue
   await upload(part,anchors)
 }
 animate=summerScene(gl,uploadMesh)(anchors)
 anchors.clear()
 if(hasMap)createDistrict(districtMap,uploadMesh)
 // Wide background slabs go last, after the foreground has written depth.
 const back=['Block','District.Streets','Ground']
 meshes.sort((a,b)=>back.indexOf(a.name)-back.indexOf(b.name))
 bind();choose('Operations')
 if(location.hash)openView()
 window.addEventListener('hashchange',openView)
 $('notice').hidden=true
}
main().catch(e=>{console.error(e);$('notice').textContent=T('error')})
