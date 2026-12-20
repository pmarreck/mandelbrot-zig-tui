import fs from 'node:fs'
import assert from 'node:assert/strict'
import {execFileSync} from 'node:child_process'

const [out, wasm, runtime, vtLicense, revision, commit, frontend] = process.argv.slice(2)
const read = path => fs.readFileSync(path,'utf8')
const base64 = path => fs.readFileSync(path).toString('base64')
const escape = s => s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('"','&quot;')
const repo = 'https://github.com/pmarreck/mandelbrot-zig-tui'
const url = 'https://pmarreck.github.io/mandelbrot-zig-tui/'
const md = read('README.md')
const intro = md.split('\n\n')[1]
const cmd = md.split('```sh\n')[1].split('\n```')[0]
const alt = md.match(/!\[([^\]]+)\]\(assets\/seahorse.png\)/)[1]
const sections = md.slice(md.indexOf('## Run locally'),md.indexOf('## Development'))
const guide = execFileSync('pandoc',['-f','gfm','-t','html5','--no-highlight'],{
	input: intro+'\n\n'+sections,encoding:'utf8'
}).replaceAll('href="assets/','href="'+repo+'/blob/yolo/assets/')
	.replace(/href="(benchmarks|docs)\//g,'href="'+repo+'/blob/yolo/$1/')
const licenses = [['Mandelbrot','LICENSE'],['Zig',runtime+'/zig-license'],
	['ghostty-web',runtime+'/LICENSE'],['Ghostty',vtLicense],['Elm packages',frontend+'/elm-LICENSE']]
const parts = {
	URL:url, REPO:repo, ALT:escape(alt), DESC:escape(intro),
	META:JSON.stringify({schema:1,kind:'guide',language:'en',revision,commit,
		sources:[repo+'/blob/'+(commit||'yolo')+'/README.md']}).replaceAll('<','\\u003c'),
	CSS:read('web/page.css'), COMMAND:escape(cmd), GUIDE:guide, REV:revision,
	ICON:'data:image/png;base64,'+base64('assets/icon.png'),
	IMAGE:'data:image/png;base64,'+base64('assets/seahorse.png'),
	WASM:base64(wasm), WORKER:read('web/worker.js'), TERMINAL:read('web/terminal.js'),
	GHOSTTY:read(runtime+'/dist/ghostty-web.umd.cjs'), APP:read('web/explorer.js'),
	LICENSE:escape(licenses.map(([name,path])=>name+'\n'+read(path)).join('\n')),

	ELM:read(frontend+'/elm.min.js')
}
// @big_o {"function":"generate.assemble","id":"assemble_page","n":"output bytes","work":"bytes written","model":"O(n)"}
function assemble(template,values) {
	const remaining = new Set(Object.keys(values))
	const html = template.replace(/@@([A-Z]+)@@/g,(_,k)=>{
		assert.ok(values[k], 'missing '+k)
		remaining.delete(k)
		return values[k]
	})
	assert.equal(remaining.size,0,'unused fields: '+[...remaining].join(', '))
	return html
}
const html = assemble(read('web/page.html'),parts)
for (const file of ['README.html','index.html']) fs.writeFileSync(out+'/'+file,html)
for (const file of ['icon.png','seahorse.png']) fs.copyFileSync('assets/'+file,out+'/'+file)
