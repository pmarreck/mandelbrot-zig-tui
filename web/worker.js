const moduleReady = WebAssembly.instantiate(Uint8Array.from(atob(encoded), c => c.charCodeAt(0)), {})
// @big_o {"function":"worker.onmessage","id":"wasm_job","n":"cells","m":"iteration limit","work":"orbit steps","model":"O(n*m)"}
onmessage = async ({data}) => {
	try {
		const {instance:{exports: wasm}} = await moduleReady
		const len = wasm.render(...data)
		if (!len) throw Error('Invalid view')
		const frame = new Uint8Array(wasm.memory.buffer,wasm.frame(),len).slice()
		postMessage(frame,[frame.buffer])
	} catch { postMessage(null) }
}
