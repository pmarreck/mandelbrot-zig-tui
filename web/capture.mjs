// Run locally with a Nix-built CLI, the pinned ghostty-web bundle and Berkeley Mono.
import {chromium} from './chromium.mjs'
import {readFileSync} from 'node:fs'
import {execFileSync} from 'node:child_process'
import assert from 'node:assert/strict'
const [native,bundle,destination] = process.argv.slice(2)
const args = ['--single-frame','--blocks','--cols','150','--rows','39',
	'--center-re','-0.7435','--center-im','0.1314','--zoom','1000','--max-iter','512']
const ansi = execFileSync(native,args).toString('base64')
await chromium(async ({js,size,capture})=>{
	await size(1200,630)
	await js('document.body.style="margin:3px 0;background:#132738";document.body.innerHTML=\'<canvas width="1200" height="624"></canvas>\'')
	await js(readFileSync(bundle,'utf8')+'\n'+readFileSync('web/terminal.js','utf8'))
	const count = await js(`(async()=>{
		const font = await new FontFace('Berkeley Mono', 'local("BerkeleyMono-Regular")').load()
		document.fonts.add(font)
		const paint = await openTerminal(150,39)
		return paint(document.querySelector("canvas"),Uint8Array.from(atob("${ansi}"),c=>c.charCodeAt(0)).subarray(0,-1))
	})()`)
	assert.equal(count,150*39)
	await capture(destination)
	console.log('Captured',args.join(' '))
})
