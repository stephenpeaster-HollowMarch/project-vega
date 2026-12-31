// The same database, store and key as artifact_page.py. Run only at the
// fixture origin in a new temporary browser profile.
async function programs(value){
  const db=await new Promise((resolve,reject)=>{
    const open=indexedDB.open('bullet-belles',1)
    open.onupgradeneeded=()=>open.result.createObjectStore('pieces')
    open.onsuccess=()=>resolve(open.result)
    open.onerror=()=>reject(open.error)
  })
  try{
    return await new Promise((resolve,reject)=>{
      const tx=db.transaction('pieces',value?'readwrite':'readonly')
      const store=tx.objectStore('pieces')
      const request=value?store.put(value,'programs'):store.get('programs')
      tx.oncomplete=()=>resolve(request.result||null)
      tx.onabort=()=>reject(tx.error)
    })
  }finally{db.close()}
}

module.exports=programs
