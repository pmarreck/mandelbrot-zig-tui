import {chromium} from './chromium.mjs'
import assert from 'node:assert/strict'
import {pathToFileURL} from 'node:url'

const url = new URL(process.argv[2] || 'result-pages/README.html',pathToFileURL(process.cwd()+'/')).href
const output = process.argv[3]
await chromium(async ({call,js:evaluate,size,navigate,capture})=>{
	// Keep probes independent of Elm's optimized internal names.
	const js = expression=>evaluate(`(()=>{
		const q=s=>document.querySelector(s), canvas=q('#view'), command=q('#command')
		const field=name=>q('[name="'+name+'"]')
		return (${expression})
	})()`)
	const wait = condition=>js(`new Promise((resolve,reject)=>{
		const deadline=performance.now()+30000
		const check=()=>{
			if (${condition}) resolve(true)
			else if (performance.now()>deadline) reject(Error(${JSON.stringify(condition)}+' at '+location.href+' '+q('#status')?.textContent+' '+command?.textContent))
			else requestAnimationFrame(check)
		}
		check()
	})`)
	const ready = (condition='true')=>wait(`q('#status')?.textContent.startsWith('Live') && (${condition})`)
	const key = key=>call('Input.dispatchKeyEvent',{type:'keyDown',key})
	const shot = suffix=>output&&capture(output+'/'+suffix+'.png')
	const pixels = ()=>js('canvas.toDataURL()')
	const mouse = (type,point,opts={})=>call('Input.dispatchMouseEvent',{type,...point,...opts})
	const wheel = (point,deltaY)=>mouse('mouseWheel',point,{deltaX:0,deltaY})
	const point = (x,y)=>js(`(()=>{const r=canvas.getBoundingClientRect();return {x:r.left+r.width*${x},y:r.top+r.height*${y}}})()`)
	const checkWidth = async()=>assert.ok(await js('document.documentElement.scrollWidth<=innerWidth'))
	const mode = value=>`q('button[data-mode="${value}"]').getAttribute('aria-pressed')==='true'`
	const current = place=>`q('[aria-current]').dataset.place==='${place}'`
	const reset = async start=>{
		await js('q("#reset").click()')
		await ready(`!location.search && ${mode('blocks')} && q('#scale').textContent==='1,000×' && field('center-re').value==='-0.7435'`)
		assert.equal(await pixels(),start)
	}
	const layout = async (width,height,mobile)=>{
		await size(width,height,mobile)
		await call('Emulation.setTouchEmulationEnabled',{enabled:mobile})
		await navigate(url)
		await ready()
		await checkWidth()
		assert.equal(await js('document.title'),'Mandelbrot-TUI')
		assert.equal(await js('q(".brand").textContent.trim()'),'Mandelbrot-TUI')
		assert.equal(await js('document.activeElement===canvas'),!mobile)
		assert.equal(await js('JSON.parse(q("#frontmatter").textContent).schema'),1)
		assert.ok(await js(`[...document.querySelectorAll("button,a,summary,canvas")].filter(el=>el.getClientRects().length).every(el=>getComputedStyle(el).cursor==="pointer")`))
		await shot(width)
	}
	for (const [width,height,mobile] of [[1360,950,false],[390,844,true]]) {
		await layout(width,height,mobile)
		const start = await pixels()
		assert.ok(start.length>20000)
		if (mobile) {
			await call('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[await point(.33,.5)]})
			await call('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]})
		} else {
			await key('ArrowLeft')
			await ready('command.textContent.includes("-0.7439")')
			await key('+')
		}
		await ready('q("#scale").textContent==="2,000×"')
		assert.notEqual(await pixels(),start)
		await reset(start)

		if (mobile) {
			const center = await point(.5,.5)
			await call('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[center]})
			await call('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{...center,x:center.x+48}]})
			await call('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]})
			await ready('+field("center-re").value < -0.7435 && command.textContent.includes(field("center-re").value)')
			assert.equal(await js('+field("zoom").value'),1000)
			assert.notEqual(await pixels(),start)
		} else {
			await js('scrollTo(0,120)')
			await wait('scrollY===120')
			const target = await point(30.5/150,9.5/38)
			assert.ok(await js(`document.elementFromPoint(${target.x},${target.y})===canvas`))
			await js('canvas.blur()')
			await wheel(target,-100)
			await ready('+field("zoom").value===2000')
			const [x,y] = await js('[+field("center-re").value,+field("center-im").value]')
			assert.ok(Math.abs(x-(-.7435-45*4/150000))<1e-12, String(x))
			assert.ok(Math.abs(y-(.1314-10*8/150000))<1e-12, String(y))
			assert.notEqual(await pixels(),start)
			await wheel(await point(75.5/150,19.5/38),100)
			await ready('+field("zoom").value===1000')
			assert.equal(await js('scrollY'),120)
			assert.equal(await js('+field("center-re").value'),x)
			assert.equal(await js('+field("center-im").value'),y)
			await mouse('mousePressed',target,{button:'left',buttons:1,clickCount:1})
			await mouse('mouseMoved',{...target,x:target.x+70},{buttons:1})
			await mouse('mouseReleased',{...target,x:target.x+70},{button:'left',clickCount:1})
			await ready(`+field("center-re").value<${x}`)
			assert.equal(await js('scrollY'),120)
			await wheel({x:5,y:300},100)
			await wait('scrollY>120')
			assert.equal(await js('+field("zoom").value'),1000)
			await js('scrollTo(0,0)')
			console.log('Wheel zoom, terminal cell, scrolled drag and outside scroll passed')
		}
		await js(`new Promise(resolve=>{
			q('[data-place="mini"]').click()
			requestAnimationFrame(()=>{
				q('#plus').click()
				q('#reset').click()
				resolve()
			})
		})`)
		await ready(`q("#scale").textContent==="1,000×" && !location.search && field("center-re").value==="-0.7435"`)
		assert.equal(await pixels(),start)
		await js('canvas.focus()')
		await key('g')
		await ready(mode('density'))
		const ascii = await pixels()
		assert.notEqual(ascii,start)
		await checkWidth()
		for (const glyph of ['density','blocks']) {
			if (glyph==='blocks') {
				await js(`q('button[data-mode="blocks"]').click()`)
				await ready(mode(glyph))
			}
			for (const place of ['set','mini','elephant','seahorse']) {
				await js(`q('[data-place="${place}"]').click()`)
				await ready(current(place))
				assert.ok(await js(mode(glyph)))
				assert.ok(await js(`command.textContent.includes('${glyph==='blocks'?'--blocks':'--glyph=density'}')`))
				if (!mobile && glyph==='blocks') await shot(place)
				assert.ok((await pixels()).length>10000)
			}
			await js('history.back()')
			await ready(current('elephant'))
			assert.ok(await js(mode(glyph)))
			await js('history.forward()')
			await ready(current('seahorse'))
			assert.equal(await pixels(),glyph==='blocks'?start:ascii)
			if (glyph==='density') {
				const href = await js('location.href')
				await navigate(url)
				await ready(mode('blocks'))
				await navigate(href)
				await ready(mode('density'))
				assert.equal(await pixels(),ascii)
			}
		}
		await js('canvas.focus()')
		await key('g')
		await ready(mode('density'))
		await key('r')
		await ready(mode('blocks'))
		assert.equal(await pixels(),start)
		console.log('Passed navigation, mode retention and reset at',width)
	}
	await layout(3440,1440,false)
	assert.ok(await js("canvas.clientWidth>1400 && q('#native').getBoundingClientRect().left>canvas.getBoundingClientRect().right"))
	await js(`q('[name="zoom"]').focus()`)
	await call('Input.dispatchKeyEvent',{type:'rawKeyDown',key:'a',code:'KeyA',windowsVirtualKeyCode:65,modifiers:2})
	await call('Input.insertText',{text:'0'})
	await js('q("#parameters").requestSubmit()')
	await wait('!q("[role=alert]").hidden')
	assert.ok(await js('q("[role=alert]").textContent.includes("Zoom") && command.textContent.includes("--zoom 1000")'))
	await js(`(()=>{for(const [k,v] of Object.entries({'center-re':'-1.12','center-im':'0.03',zoom:'50','max-iter':'380'})){
		field(k).value=v
		field(k).dispatchEvent(new Event('input',{bubbles:true}))
	} q('#parameters').requestSubmit()})()`)
	await ready('command.textContent.endsWith("--center-re -1.12 --center-im 0.03 --zoom 50 --max-iter 380")')
	assert.ok(await js('q("[role=alert]").hidden'))
	const custom = await pixels()
	const bookmark = await js('location.href')
	await navigate(url)
	await ready()
	await navigate(bookmark)
	await ready('field("max-iter").value==="380"')
	assert.equal(await pixels(),custom)
	await js(`q("details:last-child summary").focus()`)
	await call('Input.dispatchKeyEvent',{type:'keyDown',key:'Enter',code:'Enter',text:'\r',windowsVirtualKeyCode:13})
	await call('Input.dispatchKeyEvent',{type:'keyUp',key:'Enter',code:'Enter',windowsVirtualKeyCode:13})
	await wait('q("details:last-child").open')
	await layout(320,700,true)
	await navigate(url+'?place=mini&keep=1#demo')
	await ready('q("#scale").textContent==="1,000,000×"')
	assert.ok(await js(`q('[data-place="set"]').href.includes('keep=1&place=set#demo')`))
	await navigate(url+'?place=missing&view=bad')
	await ready('q("#scale").textContent==="1,000×"')
	for (const source of ['window.Worker=undefined','window.WebAssembly=undefined']) {
		const {identifier} = await call('Page.addScriptToEvaluateOnNewDocument',{source})
		await navigate(url)
		await wait('q("#status").textContent==="Static preview" && q("#preview").naturalWidth===1200')
		assert.ok(await js('q("#controls").hidden && !q("#preview").hidden'))
		await call('Page.removeScriptToEvaluateOnNewDocument',{identifier})
	}
	await call('Emulation.setScriptExecutionDisabled',{value:true})
	await navigate(url)
	await shot('static')
	const {root} = await call('DOM.getDocument')
	const {outerHTML} = await call('DOM.getOuterHTML',{nodeId:root.nodeId})
	assert.ok(outerHTML.includes('nix build') && outerHTML.includes('Native performance'))
	console.log('Passed custom rendering, validation, deep links, responsive layouts and fallback',url)
})
