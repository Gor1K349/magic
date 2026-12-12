const fs = require('node:fs');
const path = require('node:path');
const dir = __dirname;
const main = fs.readFileSync(path.join(dir, 'main.luau'), 'utf8');
const extras = fs.readFileSync(path.join(dir, 'extras.luau'), 'utf8');
const marker = '--[[ZERO_EXTRAS]]';
if (main.split(marker).length !== 2) throw new Error('Expected one extras marker');
const init = 'extras = (function()\n' + extras + '\nend)()({Gui=gui,Body=body,Make=make,Button=button,Connect=connect,Palette=palette,Color=function()return palette[colorIndex].Color end,Units=function()return CONFIG.StudsPerMeter end,SetUnits=function(n)CONFIG.StudsPerMeter=n end})\n';
fs.writeFileSync(path.join(dir, 'script.luau'), main.replace(marker, init));
console.log('Built aftermath-esp/script.luau');

