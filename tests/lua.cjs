const path=require('node:path');
const dir=process.env.FENGARI_DIR||path.dirname(require.resolve('fengari/package.json'));
const lua=require(dir+'/src/lua.js'),laux=require(dir+'/src/lauxlib.js'),{to_luastring,to_jsstring}=require(dir+'/src/fengaricore.js');
module.exports=function(code,compileOnly=false){
  const L=laux.luaL_newstate();
  for(const[n,f,e]of[['_G','lbaselib','luaopen_base'],['string','lstrlib','luaopen_string'],['table','ltablib','luaopen_table'],['math','lmathlib','luaopen_math']]){laux.luaL_requiref(L,to_luastring(n),require(dir+'/src/'+f+'.js')[e],1);lua.lua_pop(L,1)}
  let status=laux.luaL_loadstring(L,to_luastring(code));if(!compileOnly&&status===lua.LUA_OK)status=lua.lua_pcall(L,0,1,0);
  if(status!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tolstring(L,-1)));
  const result=compileOnly?'compiled':to_jsstring(lua.lua_tolstring(L,-1));lua.lua_close(L);return result;
};
