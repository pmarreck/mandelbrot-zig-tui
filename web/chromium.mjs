// Local visual verification with Chromium's DevTools pipe. No listening port.
import {spawn} from 'node:child_process'
import {mkdtempSync,writeFileSync} from 'node:fs'
import {tmpdir} from 'node:os'
import {join} from 'node:path'

export async function chromium(run) {
	const browser = spawn('chromium', ['--headless','--disable-gpu','--no-first-run',
		'--disable-background-networking','--remote-debugging-pipe',
		'--user-data-dir='+mkdtempSync(join(tmpdir(),'fractal-')), 'about:blank'],
		{stdio:['ignore','ignore','ignore','pipe','pipe']})
	let id = 0
	const pending = new Map()
	const events = new Map()
	const chunks = []
	// @big_o {"function":"chromium.receive","id":"cdp_packet","n":"packet bytes","work":"parsed bytes","model":"O(n)"}
	browser.stdio[4].setEncoding('utf8').on('data', data => {
		const parts = data.split('\0')
		chunks.push(parts[0])
		for (const part of parts.slice(1)) {
			const msg = JSON.parse(chunks.join(''))
			chunks.length = 0
			chunks.push(part)
			if (msg.id) {
				pending.get(msg.id)?.(msg)
				pending.delete(msg.id)
			} else events.get(msg.method)?.(msg.params)
		}
	})
	function send(method,params={},sessionId) {
		return new Promise((resolve,reject) => {
			pending.set(++id, m => m.error ? reject(Error(m.error.message)) : resolve(m.result))
			browser.stdio[3].write(JSON.stringify({id,method,params,sessionId})+'\0')
		})
	}
	try {
		const {targetId} = await send('Target.createTarget',{url:'about:blank'})
		const {sessionId} = await send('Target.attachToTarget',{targetId,flatten:true})
		const call = (m,p) => send(m,p,sessionId)
		await call('Page.enable')
		await call('Runtime.enable')
		const errors = []
		events.set('Runtime.exceptionThrown', ({exceptionDetails:e})=>errors.push(e.exception?.description || e.text))
		events.set('Runtime.consoleAPICalled', ({type,args})=>{
			if (type==='error' || type==='assert') errors.push(args.map(a=>a.value || a.description).join(' '))
		})
		const js = async expression => {
			if (errors.length) throw Error(errors.join('\n'))
			const r = await call('Runtime.evaluate',{expression,awaitPromise:true,returnByValue:true})
			if (r.exceptionDetails) throw Error(r.exceptionDetails.exception?.description || r.exceptionDetails.text)
			return r.result.value
		}
		const size = (width,height,mobile=false) => call('Emulation.setDeviceMetricsOverride',
			{width,height,deviceScaleFactor:1,mobile})
		const navigate = async url => {
			const loaded = new Promise(resolve=>events.set('Page.loadEventFired', resolve))
			const {errorText} = await call('Page.navigate',{url})
			if (errorText) throw Error(errorText)
			await loaded
		}
		const capture = async path => writeFileSync(path,Buffer.from((await call('Page.captureScreenshot')).data,'base64'))
		await run({call,js,size,navigate,capture})
		if (errors.length) throw Error(errors.join('\n'))
	} finally {
		await send('Browser.close')
	}
}
