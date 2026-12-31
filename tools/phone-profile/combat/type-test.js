// Isolated comparison only. Remember the enum already passed to createShader.
const shaderTypes=new WeakMap()
const create=gl.createShader
const query=gl.getShaderParameter
gl.createShader=function(type){
  const shader=create.call(this,type)
  if(shader)shaderTypes.set(shader,type)
  return shader
}
gl.getShaderParameter=function(shader,param){
  if(param===0x8b4f&&shaderTypes.has(shader))return shaderTypes.get(shader)
  return query.call(this,shader,param)
}
