import {chromium} from './chromium.mjs'
import assert from 'node:assert/strict'
import {pathToFileURL} from 'node:url'

const url = new URL(process.argv[2] || 'result-pages/README.html',pathToFileURL(process.cwd()+'/')).href
const output = process.argv[3]
await chromium(async ({call,js,size,navigate,capture})=>{
	const ready = async (condition='true')=>{
		const status = await js(`new Promise(resolve=>{
			const check = ()=>{
				const s = document.querySelector('#status').textContent
				if (s==='Static preview' || (s.startsWith('Live') && (${condition}))) resolve(s)
				else requestAnimationFrame(check)
			}
			check()
		})`)
		assert.match(status,/^Live/)
	}
	const key = key=>call('Input.dispatchKeyEvent',{type:'keyDown',key})
	const shot = suffix=>output&&capture(output+'/'+suffix+'.png')
	for (const [width,height,mobile] of [[1360,950,false],[390,844,true]]) {
		await size(width,height,mobile)
		await call('Emulation.setTouchEmulationEnabled',{enabled:mobile})
		await navigate(url)
		await ready()
		const checkWidth = async()=>assert.ok(await js('document.documentElement.scrollWidth<=innerWidth'))
		await checkWidth()
		await shot(width)
		const start = await js('canvas.toDataURL()')
		assert.ok(start.length>20000)
		assert.equal(await js('document.activeElement===canvas'),!mobile)
		assert.equal(await js('JSON.parse(q("#frontmatter").textContent).schema'),1)
		if (mobile) {
			const point = await js('(()=>{const r=canvas.getBoundingClientRect();return {x:r.x+r.width/3,y:r.y+r.height/2}})()')
			await call('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[point]})
			await call('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]})
		} else {
			await key('ArrowLeft')
			await ready('command.textContent.includes("-0.7439")')
			await key('+')
		}
		await ready('q("#scale").textContent==="2,000×"')
		assert.notEqual(await js('canvas.toDataURL()'),start)
		await js('q("#reset").click()')
		await ready('q("#scale").textContent==="1,000×"')
		assert.equal(await js('canvas.toDataURL()'),start)
		if (mobile) {
			const center = await js('(()=>{const r=canvas.getBoundingClientRect();return {x:r.x+r.width/2,y:r.y+r.height/2}})()')
			await call('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[center]})
			await call('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{...center,x:center.x+48}]})
			await call('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]})
			await ready('state.x < -0.7435 && command.textContent.includes(String(state.x))')
			assert.equal(await js('state.z'),1000)
			assert.notEqual(await js('canvas.toDataURL()'),start)
		}
		// Supersede a requested view on the next frame and check the final pixels.
		await js(`new Promise(resolve=>{
			q('[data-place="mini"]').click()
			requestAnimationFrame(()=>{
				q('#plus').click()
				q('#reset').click()
				resolve()
			})
		})`)
		await ready('q("#scale").textContent==="1,000×" && !job && !location.search')
		assert.equal(await js('canvas.toDataURL()'),start)
		await js('canvas.focus()')
		await key('g')
		await ready('document.body.dataset.live==="density"')
		assert.notEqual(await js('canvas.toDataURL()'),start)
		await checkWidth()
		for (const place of ['set','mini','elephant','seahorse']) {
			await js(`q('[data-place="${place}"]').click()`)
			await ready(`q('[aria-current]').dataset.place==="${place}" && document.body.dataset.live==='blocks'`)
			if (!mobile) await shot(place)
			assert.ok(await js('canvas.toDataURL().length>10000'))
		}
		await js('history.back()')
		await ready('q("[aria-current]").dataset.place==="elephant"')
		await js('history.forward()')
		await ready('q("[aria-current]").dataset.place==="seahorse"')
		assert.equal(await js('canvas.toDataURL()'),start)
		console.log('Passed navigation and reset at',width)
	}
	await navigate(url+'?place=mini')
	await ready('q("#scale").textContent==="1,000,000×"')
	await navigate(url+'?place=missing&view=bad')
	await ready('q("#scale").textContent==="1,000×"')
	await call('Page.addScriptToEvaluateOnNewDocument',{source:'window.WebAssembly=undefined'})
	await navigate(url)
	assert.equal(await js('document.querySelector("#status").textContent'),'Static preview')
	assert.ok(await js('document.querySelector("#preview").naturalWidth===1200 && document.querySelector("#controls").hidden'))
	await call('Emulation.setScriptExecutionDisabled',{value:true})
	await navigate(url)
	await shot('static')
	const {root} = await call('DOM.getDocument')
	const {outerHTML} = await call('DOM.getOuterHTML',{nodeId:root.nodeId})
	assert.ok(outerHTML.includes('nix build') && outerHTML.includes('Native performance'))
	console.log('Passed deep link, invalid route and fallback',url)
})
