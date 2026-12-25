extends RefCounted
## Original scalable lighthouse mark. Windows resources use this same artwork.
const SOURCE = """<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">
<defs>
 <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#0878b2"/><stop offset=".7" stop-color="#1bc7cb"/></linearGradient>
 <linearGradient id="sun" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#ffdf62"/><stop offset="1" stop-color="#ff9029"/></linearGradient>
</defs>
<rect x="6" y="6" width="244" height="244" rx="61" fill="#10334c"/>
<rect x="13" y="13" width="230" height="230" rx="54" fill="url(#sky)"/>
<circle cx="163" cy="131" r="70" fill="url(#sun)" stroke="#ffef9a" stroke-width="6"/>
<path fill="#fff4ad" d="M13 81L96 94v8l-83 22z"/>
<path fill="#fffdf0" stroke="#123550" stroke-width="9" stroke-linejoin="round" d="M68 191l19-79h48l18 79z"/>
<path fill="#ef4435" d="M83 147l51-19 5 23-62 23z"/>
<path fill="#ffd987" opacity=".48" d="M114 117h17l16 70h-24z"/>
<path fill="#11354f" d="M100 193v-15a11 11 0 0 1 22 0v15z"/>
<rect x="85" y="74" width="52" height="41" rx="4" fill="#ffd856" stroke="#11354f" stroke-width="9"/>
<path fill="#fffde1" d="M95 80h16v27H95z"/>
<path fill="none" stroke="#11354f" stroke-width="12" stroke-linecap="round" d="M75 115h72M111 37v14"/>
<path fill="#f64432" stroke="#11354f" stroke-width="9" stroke-linejoin="round" d="M73 75l38-31 38 31z"/>
<path fill="#0a567c" d="M13 178q26-13 52 0t52 0t52 0t74 0v12q-2 52-56 53H67q-54-3-54-57z"/>
<path fill="none" stroke="#fffcee" stroke-width="10" d="M13 178q26-13 52 0t52 0t52 0t74 0"/>
<path fill="none" stroke="#3bddd0" stroke-width="12" stroke-linecap="round" d="M40 203q15-4 31 3t52-1t52 1t41-2"/>
</svg>"""

static func image(size:int) -> Image:
	var result=Image.new()
	if result.load_svg_from_string(SOURCE,4.)!=OK:
		return null
	result.resize(size,size,Image.INTERPOLATE_LANCZOS)
	return result
