'use strict';
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const {build}=require('./index.cjs');
const source=path.resolve(process.argv[2]||'.');
if(!process.argv[2]||!fs.statSync(source).isDirectory())throw Error('node folder.cjs <directory>');
const session=path.join(__dirname,'sessions',crypto.randomUUID());
const categories='SkillBuilder Character Moveset Timeline Special Awakening Animations Sounds NativeVFX Particles Meshes Textures Logic Map Branches Tags Conditions Decals Mechanics Properties Other'.split(' ');
fs.mkdirSync(path.join(session,'frames'),{recursive:true});
fs.mkdirSync(path.join(session,'inputs'));
console.log(session);
for(const category of categories){
 const dir=path.join(source,category);
 if(!fs.existsSync(dir))continue;
 const files=fs.readdirSync(dir,{withFileTypes:true}).filter(f=>f.isFile()&&/\.(json|txt)$/i.test(f.name));
 for(const f of files)fs.copyFileSync(path.join(dir,f.name),path.join(session,'inputs',category+'_'+f.name),fs.constants.COPYFILE_EXCL);
}
if(!fs.readdirSync(path.join(session,'inputs')).length)throw Error('No exports in category subdirectories');
build(session);
