// Observe only advance submissions after the menu boundary. No polling loop.
function completionProbe(proto,now,preflight=false,blockProbe=false){
  const blockIndex=proto.getUniformBlockIndex
  const query=proto.getProgramParameter
  const waiting=new Map(),checks=[]
  let context,extension,active=false
  return {
    begin(){active=true},
    submitted(gl,program){
      if(!active||program.bbReal)return
      if(!context){
        context=gl
        extension=gl.getExtension('KHR_parallel_shader_compile')
      }
      if(gl!==context)throw Error('unexpected second WebGL context')
      waiting.set(program,{sent:now()})
    },
    sample(index){
      const start=now()
      let pending=0,complete=0
      for(const [program,record] of waiting){
        if(preflight&&record.linked===undefined){
          const before=now()
          record.linked=query.call(context,program,0x8b82)
          record.wait=now()-before
          record.checkedAt=index
          if(blockProbe&&record.linked){
            // Probe reflection without consuming or replacing any game lookup.
            const t=now()
            const indexOfProbe=blockIndex.call(context,program,'bbAbsentProbeBlock')
            if(indexOfProbe!==0xffffffff)throw Error('unexpected probe block')
            record.blockWait=now()-t
          }
        }
        record.sample=index
        record.age=start-record.sent
        record.ready=extension&&!preflight?query.call(context,program,extension.COMPLETION_STATUS_KHR):null
        if(record.ready===true)complete++
        if(record.ready===false)pending++
      }
      checks.push({index,complete,pending,waiting:waiting.size,ms:now()-start})
    },
    take(program){
      const record=waiting.get(program)
      if(!record)return
      waiting.delete(program)
      if(record.sample===undefined)return {late:true}
      const {sample,age,ready,linked,wait,checkedAt,blockWait}=record
      return {sample,age,ready,linked,wait,checkedAt,blockWait}
    },
    report(){return {supported:!!extension,preflight,checks}}
  }
}
