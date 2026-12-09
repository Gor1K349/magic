// Dependency-free Node.js 24 build; no network access and no obfuscation.
const fs=require('node:fs');
const path=require('node:path');
const root=__dirname;
fs.mkdirSync(path.join(root,'dist'),{recursive:true});
const modules=[['makeLogicProfile','LogicProfile.luau'],['makeMemoryBudget','MemoryBudget.luau'],['makeCreateQueue','CreateQueue.luau'],['makeCheckpoint','Checkpoint.luau'],['makeReconcile','Reconcile.luau'],['makeTransfer','Transfer.luau'],['makeSelection','Selection.luau'],['makeSelectionUI','SelectionUI.luau'],['makeCrashRecovery','CrashRecovery.luau']];
let output='-- zero JJS Builder 0.1.11 | generated from src/ | JJS place 9391468976/3695\n';
for(const[name,file]of modules)output+=`local ${name}=(function()\n${fs.readFileSync(path.join(root,'src',file),'utf8')}\nend)()\n`;
output+=fs.readFileSync(path.join(root,'src','Runtime.luau'),'utf8');
fs.writeFileSync(path.join(root,'dist','zero_jjs_builder.luau'),output);
fs.writeFileSync(path.join(root,'script.luau'),output);
console.log(`Built dist/zero_jjs_builder.luau (${Buffer.byteLength(output)} bytes)`);

