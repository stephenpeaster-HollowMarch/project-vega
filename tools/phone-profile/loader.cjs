// Instrument only the served copy. Fail closed if the Web template changes.
module.exports=function instrument(source){
  const points=[
    ["onSuccess(result['instance'], result['module']);","window.bootPoint('wasm');"],
    ["module['initFS'](paths).then(function (err) {","window.bootPoint('runtime');"],
    ['me.rtenv = module;', "window.bootPoint('fs');"],
    ["me.rtenv['copyToFS'](file.path, file.buffer);","window.bootPoint('copy',file.buffer.byteLength);"],
    ['preloader.preloadedFiles.length = 0;', "window.bootPoint('main');"],
    ['var curr=FS.read(stream,HEAP8,ptr,len,offset);',
     'if(window.packRead)window.packRead(stream,offset??stream.position,len);']
  ]
  for(const [key,hook] of points){
    if(source.split(key).length!==2)throw Error('unexpected template: '+key)
    source=source.replace(key,()=>hook+key)
  }
  return source
}
