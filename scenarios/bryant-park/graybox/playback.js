'use strict'
// A slow renderer can reuse colour and depth for the static park between
// daylight updates. The guests, their chairs and their shadows stay live.
function playbackCache(gl,link){
 const vs=`
 uniform mat4 view,sun;
 out vec2 uv;
 flat out mat4 toSun;
 void main(){
   uv=vec2((gl_VertexID<<1)&2,gl_VertexID&2);
   gl_Position=vec4(uv*2.-1.,0.,1.);
   toSun=sun*inverse(view);
 }`
 const fs=`
 in vec2 uv;
 flat in mat4 toSun;
 uniform highp sampler2D backdrop,sceneZ;
 uniform highp sampler2DShadow depth;
 uniform float strength;
 out vec4 color;
 void main(){
   float z=texture(sceneZ,uv).r;
   gl_FragDepth=z;
   color=texture(backdrop,uv);
   if(strength>0.){
     vec4 p=toSun*vec4(uv*2.-1.,z*2.-1.,1.);
     vec3 q=p.xyz/p.w*.5+.5;
     if(min(min(q.x,q.y),min(1.-q.x,1.-q.y))>.005){
       // The upper right quadrant holds only the moving casters.
       float v=texture(depth,vec3(.5+q.xy*.5,q.z-.000035));
       color.rgb*=mix(vec3(1.),vec3(.60,.68,.81),strength*(1.-v));
     }
   }
 }`
 const textures=[]
 let frame,copy,width,height,lastKey,lastTime,light,slow=0,recovery=0,enabled=false
 function allocate(w,h){
   copy??=link(vs,fs)
   frame??=gl.createFramebuffer()
   gl.bindFramebuffer(gl.FRAMEBUFFER,frame)
   for(const [unit,format,attachment] of [[6,gl.RGBA8,gl.COLOR_ATTACHMENT0],[7,gl.DEPTH_COMPONENT24,gl.DEPTH_ATTACHMENT]]){
     gl.activeTexture(gl.TEXTURE0+unit)
     if(textures[unit])gl.deleteTexture(textures[unit])
     const tex=textures[unit]=gl.createTexture()
     gl.bindTexture(gl.TEXTURE_2D,tex)
     gl.texStorage2D(gl.TEXTURE_2D,1,format,w,h)
     gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.NEAREST)
     gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.NEAREST)
     gl.framebufferTexture2D(gl.FRAMEBUFFER,attachment,gl.TEXTURE_2D,tex,0)
   }
   gl.activeTexture(gl.TEXTURE0)
   gl.bindFramebuffer(gl.FRAMEBUFFER,null)
   width=w;height=h
 }
 function sample(dt){
   if(dt<=0)return
   slow=dt>50?slow+1:0
   recovery=dt<24?recovery+1:0
   if(slow>=5)enabled=true
   if(recovery>150)enabled=false
 }
 function prepare(w,h,key,minute,current){
   if(w!==width||h!==height){allocate(w,h);lastKey=null}
   const refresh=lastKey!==key||minute<lastTime||minute-lastTime>=2||current.sun===0&&light.sun>0
   if(refresh){
     lastKey=key;lastTime=minute;light=current
   }
   return {frame,refresh,light}
 }
 function restore(view,sun,strength){
   gl.useProgram(copy)
   const u=k=>gl.getUniformLocation(copy,k)
   gl.uniformMatrix4fv(u('view'),false,view)
   gl.uniformMatrix4fv(u('sun'),false,sun)
   gl.uniform1i(u('backdrop'),6);gl.uniform1i(u('sceneZ'),7);gl.uniform1i(u('depth'),0)
   gl.uniform1f(u('strength'),strength)
   gl.drawArrays(gl.TRIANGLES,0,3)
 }
 return {sample,prepare,restore,get enabled(){return enabled},invalidate(){lastKey=null}}
}
if(typeof module!=='undefined')module.exports=playbackCache
