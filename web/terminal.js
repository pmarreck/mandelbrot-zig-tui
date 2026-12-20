// Low-level ghostty-web adapter. The caller supplies complete ANSI frames.
async function openTerminal(cols, rows) {
	const ghostty = await GhosttyWeb.Ghostty.load()
	const term = ghostty.createTerminal(cols, rows, {
		scrollbackLimit: 0, bgColor: 0x132738, fgColor: 0xffffff, cursorColor: 0xf0cc09,
		palette: [0x000000,0xff0000,0x38de21,0xffe50a,0x1460d2,0xff005d,0x00bbbb,0xbbbbbb,
			0x555555,0xf40e17,0x3bd01d,0xedc809,0x5555ff,0xff55ff,0x6ae3fa,0xffffff]
	})
	// Draw quadrant glyphs edge to edge even on devices missing block fonts.
	const blocks = ' ▗▖▄▝▐▞▟▘▚▌▙▀▜▛█'
	// @big_o {"function":"terminal.paint","id":"paint_frame","n":"cells","work":"cell draws","model":"O(n)"}
	return function paint(canvas, ansi) {
		term.write(ansi)
		term.update()
		const ctx = canvas.getContext('2d', {alpha:false})
		const w = canvas.width / cols, h = canvas.height / rows
		ctx.font = (h * .84) + 'px "Berkeley Mono", monospace'
		ctx.textBaseline = 'middle'
		ctx.textAlign = 'center'
		const cells = term.getViewport()
		for (let i = 0; i < cells.length; ++i) {
			const c = cells[i], x = i % cols * w, y = Math.floor(i / cols) * h
			const fg = 'rgb('+c.fg_r+','+c.fg_g+','+c.fg_b+')'
			const bg = 'rgb('+c.bg_r+','+c.bg_g+','+c.bg_b+')'
			const inverse = c.flags & GhosttyWeb.CellFlags.INVERSE
			ctx.fillStyle = inverse ? fg : bg
			ctx.fillRect(x,y,w,h)
			const ch = String.fromCodePoint(c.codepoint)
			const mask = blocks.indexOf(ch)
			ctx.fillStyle = inverse ? bg : fg
			if (mask < 0) ctx.fillText(ch,x+w/2,y+h/2,w)
			else for (let k=0; k<4; k++) {
				if (mask & (8>>k)) ctx.fillRect(x+(k%2)*w/2,y+(k>>1)*h/2,w/2,h/2)
			}
		}
		term.markClean()
		return cells.length
	}
}
