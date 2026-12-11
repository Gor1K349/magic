const fs=require('node:fs'),path=require('node:path');
const run=require('./lua.cjs');
const src=fs.readFileSync(path.join(__dirname,'../src/Transfer.luau'),'utf8');
const test=fs.readFileSync(path.join(__dirname,'transparency.test.lua'),'utf8');
console.log(run('local makeTransfer=(function()\n'+src+'\nend)()\n'+test));
