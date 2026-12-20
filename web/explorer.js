const q = selector => document.querySelector(selector)
const canvas = q('#view'), command = q('#command'), statusLine = q('#status')
const cols = 150, rows = 38
const opening = command.textContent.split(/\s+/)
const start = ['--center-re','--center-im','--zoom','--max-iter'].map(k => +opening[opening.indexOf(k)+1])
const links = [...document.querySelectorAll('[data-place]')]
const modes = [...document.querySelectorAll('[data-mode]')]
const clamp = (v,min,max) => Math.max(min, Math.min(max,v))
const bound = v => clamp(v,-4,4)
let state, paint, worker, job, scheduled, dragging

function route() {
	const params = new URL(location.href).searchParams
	const link = links.find(a=>a.dataset.place === params.get('place')) || links[0]
	const values = link.dataset.view ? link.dataset.view.split(' ').map(Number) : start
	const custom = params.get('view')
	if (custom && custom.length < 96) {
		const [x,y,z,mode,...rest] = custom.split(',')
		if (rest.length===0 && x && y && Math.abs(x)<=4 && Math.abs(y)<=4 && +z>=1 && +z<=1e9 && ['blocks','density'].includes(mode))
			return {x:+x,y:+y,z:+z,limit:values[3],mode,place:link.dataset.place}
	}
	return {x:values[0],y:values[1],z:values[2],limit:values[3],mode:'blocks',place:link.dataset.place}
}

function destination(place) {
	const u = new URL(location.href)
	u.searchParams.delete('view')
	if (place) u.searchParams.set('place',place)
	else u.searchParams.delete('place')
	return u
}
function jump(place) {
	const u = destination(place)
	if (u.href !== location.href) history.pushState(null,'',u)
	state = route()
	draw()
}
function move(patch) {
	state = {...state,...patch}
	const {x,y,z,mode} = state
	const url = new URL(location.href)
	url.searchParams.set('view',[x,y,z,mode].join(','))
	history.replaceState(null,'',url)
	draw()
}
function zoom(factor,dx=0,dy=0) {
	const {x,y,z} = state
	move({x:bound(x+4*dx/z),y:bound(y+8*rows*dy/(cols*z)),z:clamp(z*factor,1,1e9)})
}

function fallback() {
	cancelAnimationFrame(scheduled)
	window.onpopstate = null
	worker?.terminate()
	worker = null
	q('#preview').hidden = false
	for (const el of [canvas,q('#controls'),q('#keys'),q('#copy')]) el.hidden = true
	statusLine.textContent = 'Static preview'
	q('#hint').textContent = 'The live terminal is unavailable. Use the command below to explore this spiral locally.'
	command.textContent = opening.join(' ')
	q('#grid').textContent = ''
	q('#position').textContent = start[0]+' + '+start[1]+'i'
	q('#scale').textContent = start[2].toLocaleString('en-US')+'×'
	document.body.removeAttribute('data-live')
}

// Keep only the newest request. Closing a busy worker cancels its Wasm call.
function draw() {
	cancelAnimationFrame(scheduled)
	scheduled = requestAnimationFrame(()=>{
		if (job) {
			worker.terminate()
			worker = null
		}
		try {
			if (!worker) {
				const source = 'const encoded="'+q('#renderer').textContent+'";\n'+q('#worker').textContent
				const url = URL.createObjectURL(new Blob([source],{type:'text/javascript'}))
				worker = new Worker(url)
				URL.revokeObjectURL(url)
				worker.onerror = fallback
				worker.onmessage = event => {
					if (event.target !== worker) return
					const requested = job
					job = null
					if (!event.data) return fallback()
					if (requested === state) {
						try { paint(canvas,event.data); show() } catch { fallback() }
					}
				}
			}
			job = state
			statusLine.textContent = 'Rendering…'
			const {x,y,z,limit,mode} = job
			worker.postMessage([cols,rows,x,y,z,limit,Number(mode==='blocks')])
		} catch { fallback() }
	})
}

function show() {
	const {x,y,z,mode,place,limit} = state
	const first = !document.body.hasAttribute('data-live')
	q('#preview').hidden = true
	for (const el of [canvas,q('#controls'),q('#keys'),q('#copy')]) el.hidden = false
	document.body.dataset.live = mode
	q('#hint').textContent = 'Tap any point to zoom in. Drag to pan, or focus the view and use the arrow keys and + / −.'
	statusLine.textContent = 'Live · WebAssembly'
	q('#scale').textContent = z.toLocaleString('en-US',{maximumFractionDigits:3})+'×'
	q('#position').textContent = +x.toPrecision(14)+(y<0?' − ':' + ')+Math.abs(+y.toPrecision(14))+'i'
	q('#grid').textContent = cols+' × '+rows+'  /  '+limit+' iterations'
	command.textContent = opening[0]+' '+(mode==='blocks'?'--blocks':'--glyph=density')+
		' --center-re '+x+' --center-im '+y+' --zoom '+z+' --max-iter '+limit
	q('#copy').textContent = 'Copy command'
	for (const a of links) {
		a.href = destination(a.dataset.place)
		if (a.dataset.place === place) {
			a.setAttribute('aria-current','location')
			document.title = a.querySelector('span').textContent+' · Mandelbrot'
		} else a.removeAttribute('aria-current')
	}
	for (const b of modes) b.setAttribute('aria-pressed',b.dataset.mode===mode)
	if (first && document.activeElement === document.body && !location.hash &&
			innerWidth >= 800 && navigator.maxTouchPoints===0) canvas.focus({preventScroll:true})
}

function controls() {
	for (const a of links) a.onclick = event => {
		if (event.ctrlKey || event.metaKey || event.altKey || event.shiftKey || event.button) return
		event.preventDefault()
		jump(a.dataset.place)
	}
	for (const b of modes) b.onclick = ()=>move({mode:b.dataset.mode})
	window.onpopstate = ()=>{state=route();draw()}
	q('#minus').onclick = ()=>zoom(.5)
	q('#plus').onclick = ()=>zoom(2)
	q('#reset').onclick = ()=>jump(null)
	q('#copy').onclick = async event => {
		const b = event.currentTarget
		try {
			await navigator.clipboard.writeText(command.textContent)
			b.textContent = 'Copied'
		} catch {
			const range = document.createRange()
			range.selectNodeContents(command)
			getSelection().removeAllRanges()
			getSelection().addRange(range)
			b.textContent = 'Select and copy'
		}
	}
	canvas.onkeydown = e=>{
		if (e.metaKey || e.ctrlKey || e.altKey) return
		switch (e.key.toLowerCase()) {
			case '+': case '=': zoom(2); break
			case '-': zoom(.5); break
			case 'arrowup': zoom(1,0,-.1); break
			case 'arrowdown': zoom(1,0,.1); break
			case 'arrowleft': zoom(1,-.1); break
			case 'arrowright': zoom(1,.1); break
			case 'g': move({mode:state.mode==='blocks'?'density':'blocks'}); break
			case 'r': jump(null); break
			default: return
		}
		e.preventDefault()
	}
	canvas.onpointerdown = e=>{
		if (!e.isPrimary || e.button!==0) return
		canvas.setPointerCapture(e.pointerId)
		dragging = e
	}
	canvas.onpointermove = e=>{
		if (e.pointerId!==dragging?.pointerId) return
		canvas.style.transform = 'translate('+(e.clientX-dragging.clientX)+'px,'+(e.clientY-dragging.clientY)+'px)'
	}
	canvas.onpointercancel = ()=>{dragging=null;canvas.style.transform=''}
	canvas.onpointerup = e=>{
		if (e.pointerId!==dragging?.pointerId) return
		const dx = dragging.clientX-e.clientX, dy = dragging.clientY-e.clientY
		canvas.onpointercancel()
		const box = canvas.getBoundingClientRect()
		if (Math.hypot(dx,dy)>4) zoom(1,dx/box.width,dy/box.height)
		else zoom(2,(e.clientX-box.left)/box.width-.5,(e.clientY-box.top)/box.height-.5)
	}
}
if (typeof WebAssembly === 'undefined' || typeof Worker === 'undefined') fallback()
else openTerminal(cols,rows).then(drawFrame=>{
	paint = drawFrame
	state = route()
	controls()
	draw()
}).catch(fallback)
