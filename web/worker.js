let ready
// @big_o {"function":"worker.onmessage","id":"wasm_job","n":"cells","m":"iteration limit","work":"orbit steps","model":"O(n*m)"}
onmessage = async ({data:{id,args}}) => {
	try {
		ready ??= WebAssembly.instantiate(Uint8Array.from(atob(encoded), c => c.charCodeAt(0)), {})
		const {instance:{exports: wasm}} = await ready
		const len = wasm.render(...args)
		if (!len) throw Error('Invalid view')
		const frame = new Uint8Array(wasm.memory.buffer,wasm.frame(),len).slice()
		postMessage({id,frame},[frame.buffer])
	} catch { postMessage({id,frame:null}) }
}
