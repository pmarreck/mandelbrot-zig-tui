// Platform adapter for the single Elm mount. All view decisions live in Elm.
;(() => {
	const get = id => document.getElementById(id)
	const readLocation = () => {
		const p = new URLSearchParams(location.search)
		const route = {}
		for (const name of ['place','mode','view']) {
			route[name] = p.get(name) ?? ''
			p.delete(name)
		}
		return {...route, extra:p.toString(), hash:location.hash}
	}
	const flags = {
		location:readLocation(), command:get('command').textContent,
		picture:get('preview').parentElement.querySelector('source').srcset,
		alt:get('preview').alt
	}
	const app = Elm.Main.init({node:get('explorer'), flags})
	const send = app.ports.response.send
	const surface = get('view')
	if (!surface) return
	const events = new AbortController()
	const options = {signal:events.signal}
	const cols = 150, rows = 38
	let active, worker, painter, scheduled, busy = false

	const discard = () => {
		active = undefined
		cancelAnimationFrame(scheduled)
		worker?.terminate()
		worker = undefined
		busy = false
	}
	const fail = (id, reason) => {
		if (id !== active) return
		discard()
		send({type:'failed',id,reason})
	}
	const spawn = () => {
		const source = 'const encoded="'+get('renderer').textContent+'";\n'+get('worker').textContent
		const url = URL.createObjectURL(new Blob([source],{type:'text/javascript'}))
		try {
			const instance = new Worker(url)
			instance.onerror = event => {
				if (worker === instance) fail(active,'The rendering worker failed.')
				event.preventDefault()
			}
			instance.onmessage = ({data}) => {
				if (worker !== instance) return
				if (!data || data.id !== active || !(data.frame instanceof Uint8Array) || !data.frame.length)
					return fail(active,'The renderer returned an invalid frame.')
				busy = false
				try {
					if (painter(surface,data.frame) !== cols * rows) throw Error()
					send({type:'painted',id:data.id})
				} catch { fail(data.id,'Could not draw the terminal cells.') }
			}
			return instance
		} finally { URL.revokeObjectURL(url) }
	}
	const render = async m => {
		if (typeof WebAssembly === 'undefined' || typeof Worker === 'undefined')
			return fail(m.id,'This browser needs WebAssembly and workers.')
		try {
			painter ??= await (terminal ??= openTerminal(cols,rows))
			if (active !== m.id) return
			worker ??= spawn()
			busy = true
			worker.postMessage({id:m.id,args:[cols,rows,m.x,m.y,m.zoom,m.limit,Number(m.mode==='blocks')]})
		} catch { fail(m.id,'Could not start the terminal or rendering worker.') }
	}
	let terminal
	function handle(m) {
		switch (m.type) {
			case 'copy':
				Promise.resolve().then(()=>navigator.clipboard.writeText(m.text)).then(
					()=>send({type:'copied',id:m.id,ok:true}),
					()=>send({type:'copied',id:m.id,ok:false}))
				return
			case 'stop':
				discard()
				events.abort()
				return
			case 'cancel':
				discard()
				history.replaceState(null,'',m.href)
				document.title = m.title
				return
			case 'render':
				if (busy) discard()
				cancelAnimationFrame(scheduled)
				active = m.id
				try {
					if (m.history !== 'keep' && new URL(m.href,location.href).href !== location.href)
						history[m.history === 'push' ? 'pushState' : 'replaceState'](null,'',m.href)
					document.title = m.title
					scheduled = requestAnimationFrame(()=>render(m))
				} catch { fail(m.id,'Could not update this view’s address.') }
				return
			default: throw Error('Unknown Elm request')
		}
	}
	app.ports.request.subscribe(handle)
	surface.addEventListener('pointerdown', e => {
		if (e.isPrimary && e.button===0) surface.setPointerCapture(e.pointerId)
	},options)
	const focus = new MutationObserver(()=>{
		if (surface.hidden) return
		focus.disconnect()
		if (document.activeElement===document.body && !location.hash &&
			innerWidth>=800 && navigator.maxTouchPoints===0) surface.focus({preventScroll:true})
	})
	focus.observe(surface,{attributes:true,attributeFilter:['hidden']})
	events.signal.addEventListener('abort',()=>focus.disconnect(),{once:true})
	const navigate = () => send({type:'navigate',location:readLocation()})
	window.addEventListener('popstate',navigate,options)
	window.addEventListener('pageshow',e=>{ if (e.persisted) navigate() },options)
	window.addEventListener('pagehide',e=>{
		discard()
		if (!e.persisted) {
			app.ports.request.unsubscribe(handle)
			events.abort()
		}
	},options)
})()
