const fs=require('fs'),vm=require('vm'),assert=require('assert');
const path=process.argv[2]+'/eman_ver3/js/Module_script/MD_00_PhieuYeuCauCapNhatHH.js';
const text=fs.readFileSync(path).toString('utf16le');
const code=text.slice(text.indexOf('//start CA_01_HieuLucCapNhatTT'),text.indexOf('//end CA_01_HieuLucCapNhatTT'));
function setup(){
  let opts,requests=[],reload=0,closed=0,display='', label='Kiểm tra';
  const el={append(){},find(){return el},text(x){display=x},button(a,b,c){if(b==='label')label=c},dialog(v){if(typeof v==='object')opts=v;return el},jqGrid(){return 'voucher'},0:{triggerToolbar(){reload++}}};
  const $=()=>el;
  $.ajax=(o)=>{let r={o,done(f){r.success=f;return r},fail(f){r.error=f;return r}};requests.push(r);return r}; $.ajaxSettings={xhr:()=>({})};
  const context={$,get_Forminfor:function(){return {}},Logo_Center(){},Close_Form(){closed++},setInterval(){return 1},clearInterval(){},Date,alert(){}};
  vm.runInNewContext(code,context); context.CA_01_HieuLucCapNhatTT('gridA',null,'',null,null,null);
  return {click:()=>opts.buttons[0].click(),requests,opts,get reload(){return reload},get closed(){return closed},get display(){return display},get label(){return label}};
}
let a=setup(); a.click(); assert.equal(a.requests[0].o.data.mode,'preflight'); a.click();assert.equal(a.requests.length,1);a.requests[0].success({ok:false,message:'bad'});assert.equal(a.reload,0);a.click();assert.equal(a.requests[1].o.data.mode,'preflight');
a=setup();a.click();a.requests[0].error();assert.equal(a.reload,0);assert.match(a.display,/Chưa gửi/);
a=setup();a.click();a.requests[0].success({ok:true,token:'token',total:9918,sampleCount:3,maxApiMs:15,estimatedApiMs:148770});assert.equal(a.requests.length,1);assert.equal(a.label,'Hiệu Lực');a.click();assert.equal(a.requests[1].o.data.guardToken,'token');assert.equal(a.requests[1].o.data.mode,'apply');assert.equal(a.opts.beforeClose(),false);a.click();assert.equal(a.requests.length,2);
let x=a.requests[1].o.xhr();x.responseText='ANCO_GUARD {"kind":"progress","done":1,"total":9918,"phase":"map","message":"working","runId":"abc"}\n';x.onprogress();assert.match(a.display,/1\/9918/);a.requests[1].success(x.responseText+'ANCO_GUARD {"kind":"final","ok":true,"message":"done"}\n');assert.equal(a.reload,1);assert.equal(a.closed,1);
a=setup();a.click();a.requests[0].success({ok:true,token:'t',total:1});a.click();a.requests[1].success('<html>success</html>');assert.equal(a.reload,0);assert.match(a.display,/Không nhận/);a.click();assert.equal(a.requests.length,2);
a=setup();a.click();a.requests[0].success({ok:true,token:'t',total:1});a.click();a.requests[1].error();assert.equal(a.reload,0);assert.match(a.display,/chưa xác định/);a.click();assert.equal(a.requests.length,2);
console.log('UI mock 5/5 PASS (preflight, fail, progress+success, invalid final, disconnect)');
