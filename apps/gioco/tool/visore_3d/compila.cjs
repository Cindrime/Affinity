// Eseguire npm install e node compila.cjs in tool/visore_3d.
const fs=require('node:fs');
const {buildSync}=require('esbuild');
const result=buildSync({nodePaths:require('node:module').globalPaths,entryPoints:['scena.js'],bundle:true,format:'iife',target:'es2020',minify:true,write:false});
const license=fs.readFileSync(require.resolve('three').replace(/build[\\/]three.cjs$/,'LICENSE'),'utf8');
const script=result.outputFiles[0].text.replace(/<\/script/gi,'<\\/script');
const html=`<!DOCTYPE html><html><head><meta charset="utf-8">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data: blob:; connect-src data: blob:; base-uri 'none'; form-action 'none'">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
<style>html,body,canvas{display:block;width:100%;height:100%;margin:0;overflow:hidden;background:transparent;touch-action:none;overscroll-behavior:none}</style>
</head><body><!-- ${license} --><canvas></canvas><script>${script}</script></body></html>`;
fs.writeFileSync('../../assets/modelli3d/visore.html',html);
