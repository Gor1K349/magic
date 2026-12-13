const fs = require('node:fs');
const path = require('node:path');
const dir = __dirname;
const main = fs.readFileSync(path.join(dir, 'main.luau'), 'utf8');
const wrapped = name => '(function()\n' + fs.readFileSync(path.join(dir, name + '.luau'), 'utf8') + '\nend)()';
const common = 'Gui=gui,Make=make,Connect=connect,UI=U,Color=function()return playerTint or palette[state.Color].Color end,Units=function()return CONFIG.StudsPerMeter end';
const inserts = {
  ZERO_UI: 'local makeUI=' + wrapped('ui'),
  ZERO_PICKERS: wrapped('pickers') + '(U,{Gui=D.Gui,Make=M,Connect=C,Group=group,Text=text,Button=button,Grow=grow})',
  ZERO_EXTRAS: 'E=' + wrapped('extras') + '({' + common + ',Palette=palette,SetUnits=function(n)CONFIG.StudsPerMeter=n end})',
  ZERO_TARGETING: 'F=' + wrapped('targeting') + '({' + common + ',Palette=palette,CarrySelf=carrySelf,Items=itemData,VisibilityRange=function()return state.Range end,CircleRadius=function()return E.CircleRadius()end})',
  ZERO_CHAMS: 'V=' + wrapped('chams') + '({' + common + ',LocalBody=function()local ref=gui:FindFirstChild("LocalBody");return ref and ref.Value end})',
  ZERO_EFFECTS: 'X=' + wrapped('effects') + '({' + common + '})',
  ZERO_INVENTORY: 'local itemData=' + wrapped('inventory') + '()',
  ZERO_CONFIGS: 'local configLibrary=' + wrapped('configs') + '({UI=U,Snapshot=snapshot,Apply=apply,Preset=preset})',
};
let source = main;
for (const [key, value] of Object.entries(inserts)) {
  const marker = '--[[' + key + ']]';
  if (source.split(marker).length !== 2) throw new Error('Expected one marker: ' + key);
  source = source.replace(marker, value);
}
fs.writeFileSync(path.join(dir, 'script.luau'), source);
console.log('Built aftermath-esp/script.luau');

