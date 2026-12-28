"""Rigenera le miniature dai GLB con l'illuminazione del visore locale.
Eseguire dopo npm install, con Python, Playwright e Chromium installati.
"""
import base64
import os
from pathlib import Path
import subprocess
import sys
from playwright.sync_api import sync_playwright

os.chdir(Path(__file__).resolve().parent)
modelli = Path('../../assets/modelli3d')
dest = modelli / 'miniature'
dest.mkdir(exist_ok=True)
scena = Path('scena.js').read_text()
# Riuso di renderer e luci tra le miniature, solo nello strumento di sviluppo.
scena = scena.replace('    setup();', '    if(!renderer)setup();')
scena += """
window.miniatura=async (data,disco)=>{
 if(mesh){scene.remove(mesh);release(mesh);mesh=null}
 pending=false;
 await load(data);
 if(!mesh||closed)throw new Error('Modello non caricato');
 camera.zoom=disco?1.125:1;
 camera.updateProjectionMatrix();
 renderer.render(scene,camera);
 return canvas.toDataURL('image/webp',.94);
}
"""
bundle = subprocess.check_output(['node', '-e', """
process.stdout.write(require('esbuild').buildSync({
 nodePaths:require('node:module').globalPaths,
 stdin:{contents:require('fs').readFileSync(0,'utf8'),resolveDir:process.cwd()},
 bundle:true,minify:true,write:false
}).outputFiles[0].text)
"""], input=scena, text=True)
with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.getenv('CHROMIUM', '/usr/bin/chromium'),
        args=['--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-dev-shm-usage'])
    page = browser.new_page(viewport=dict(width=320,height=320))
    page.set_content('<style>body{margin:0}canvas{width:100%;height:100%}</style><canvas></canvas>')
    page.add_script_tag(content=bundle)
    for f in sorted(modelli.glob('*.glb')):
        if sys.argv[1:] and f.stem not in sys.argv[1:]:
            continue
        data = base64.b64encode(f.read_bytes()).decode()
        url = page.evaluate('([d,r])=>window.miniatura(d,r)', [data,f.stem=='0030'])
        assert url.startswith('data:image/webp;base64,')
        (dest / f.with_suffix('.webp').name).write_bytes(base64.b64decode(url.split(',')[1]))
        print(f.stem, flush=True)
    browser.close()
