import {readFileSync,readdirSync} from "node:fs";
// Elenca punti da rivedere, senza dedurre il fuso dai nomi delle variabili.
for (const file of ["worker.js",...readdirSync("eco").filter(f=>f.endsWith(".js")).map(f=>"eco/"+f)]) {
  const righe=readFileSync(file,"utf8").split("\n");
  for (const [i,r] of righe.entries()) {
    if (/\bDate\b|\bIntl\.DateTimeFormat|timeZone:|\.get(?:UTC)?(?:Day|Month|Hours|FullYear|Date)\(|86400|86_400|\.toISOString\(/.test(r))
      console.log(file+":"+(i+1),r.trim().slice(0,140));
  }
}
