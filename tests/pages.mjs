import {execFileSync} from 'node:child_process'
import assert from 'node:assert/strict'
import fs from 'node:fs'

const [native, site] = process.argv.slice(2)
const page = site + '/README.html'
assert.ok(fs.existsSync(page), 'Nix must supply the interactive README')
const html = fs.readFileSync(page, 'utf8')
const tags = [...html.matchAll(/<script type="application\/json" id="frontmatter">([^<]+)<\/script>/g)]
assert.equal(tags.length, 1)
const meta = JSON.parse(tags[0][1])
assert.equal(meta.schema, 1)
assert.equal(meta.kind, 'guide')
assert.match(html, /<title>Mandelbrot-TUI<\/title>/)
assert.match(html, /content="Mandelbrot-TUI"/)
assert.ok(html.includes("Elm.Main.init("))
const data = html.match(/id="renderer" type="application\/wasm">([\w+/=]+)</)
assert.ok(data, 'embedded Mandelbrot module')
const mod = new WebAssembly.Module(Buffer.from(data[1], 'base64'))
assert.deepEqual(WebAssembly.Module.imports(mod), [])
const wasm = new WebAssembly.Instance(mod).exports
const views = [[40,16,-.5,0,1,256],[87,23,-.7435,.1314,1000,512],[160,44,-1,0,8,128],
	[150,38,-1.12,.03,50,380]]
for (const [w,h,x,y,z,i] of views) {
	for (const mode of ['density','blocks']) {
		const args = ['--single-frame','--glyph='+mode,'--cols',w,'--rows',h+1,'--center-re',x,'--center-im',y,'--zoom',z,'--max-iter',i]
		const frame = execFileSync(native,args.map(String))
		const cut = frame.lastIndexOf('\r\n\x1b[0m\x1b[7m')
		assert.ok(cut > 0)
		const length = wasm.render(w,h,x,y,z,i,Number(mode==='blocks'))
		const bytes = Buffer.from(wasm.memory.buffer, wasm.frame(), length)
		assert.equal(bytes.compare(frame.subarray(0,cut)), 0, mode+' ANSI frame differs from CLI at '+w+'×'+h)
	}
}
for (const args of [[0,1],[161,1],[1,49],[1,1,NaN],[1,1,0,Infinity],[1,1,0,0,0],[1,1,0,0,1,1025]]) {
	const input = [60,23,-.5,0,1,256,0]
	assert.equal(wasm.render(...Object.assign(input,args)),0)
}
console.log('Pages:',views.length*2,'identical native/Wasm frames, invalid bounds rejected')
