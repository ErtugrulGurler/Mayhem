import {writeFileSync,mkdirSync} from 'node:fs';
function texture(){
 const N=128,raw=[];
 for(let y=0;y<N;y++){raw.push(0);for(let x=0;x<N;x++){let tile=Math.floor(x/32)+4*Math.floor(y/32),u=x%32,v=y%32;let noise=((Math.imul(x+17,374761393)^Math.imul(y+31,668265263))>>>24)/255-.5;let t=.93;
 if(tile===0)t=.84+.10*Math.sin(u*1.3+Math.sin(v*.24)*1.4)+.055*Math.sin(u*2.1-v*.09)+noise*.08;
 else if(tile===1)t=.89+.055*Math.sin(u*.66+v*.42)+.045*Math.cos(u*.33-v*.9)+noise*.09;
 else if(tile===2)t=.85+.06*Math.cos(v*.6)+noise*.13;
 else if(tile===3)t=.91+.045*Math.sin(u*.3+v*.4)+noise*.05;
 else if(tile===4)t=.86+.085*Math.sin(u*.43+v*.3)+noise*.12;
 else if(tile===5)t=.85+.085*Math.sin(u*1.9)+noise*.07;
 else t=.92+noise*.09;
 let q=Math.round(Math.max(0,Math.min(1,t))*255);raw.push(q,q,q);
 }}
 const be=n=>[(n>>>24)&255,(n>>>16)&255,(n>>>8)&255,n&255];
 function chunk(name,data){let a=[...name].map(c=>c.charCodeAt(0)).concat(data),crc=0xffffffff;for(let b of a){crc^=b;for(let k=0;k<8;k++)crc=(crc>>>1)^((crc&1)?0xedb88320:0);}return [...be(data.length),...a,...be((crc^0xffffffff)>>>0)];}
 let z=[0x78,0x01,1,raw.length&255,raw.length>>>8,(~raw.length)&255,((~raw.length)>>>8)&255,...raw],a=1,b=0;for(let q of raw){a=(a+q)%65521;b=(b+a)%65521;}z.push(...be((b<<16)|a));
 return new Uint8Array([137,80,78,71,13,10,26,10,...chunk("IHDR",[...be(N),...be(N),8,2,0,0,0]),...chunk("IDAT",z),...chunk("IEND",[])]);
}
function buildNature(name){
 const p=[],n=[],uv=[],color=[],idx=[];
 const norm=v=>{let l=Math.hypot(...v)||1;return v.map(x=>x/l)},cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
 const rgb=h=>[0,2,4].map(i=>Math.pow(parseInt(h.slice(i,i+2),16)/255,2.2));
 function vert(pt,normal,u,v,t,hex,shade=1){p.push(...pt);n.push(...normal);uv.push((t%4+(2+28*u)/32)/4,(Math.floor(t/4)+(2+28*v)/32)/4);color.push(...rgb(hex).map(x=>Math.min(1,x*shade)),1);}
 function tube(points,radii,hex,t=0,sides=9){
  const start=p.length/3;
  for(let j=0;j<points.length;j++){let a=points[Math.max(0,j-1)],b=points[Math.min(points.length-1,j+1)],axis=norm(b.map((x,i)=>x-a[i])),u=norm(cross(axis,Math.abs(axis[1])>.9?[1,0,0]:[0,1,0])),v=cross(axis,u);
   for(let k=0;k<=sides;k++){let ang=k*2*Math.PI/sides,nn=u.map((q,i)=>q*Math.cos(ang)+v[i]*Math.sin(ang)),r=radii[j]*(1+.07*Math.sin(ang*3+.7*j));vert(points[j].map((q,i)=>q+r*nn[i]),nn,k/sides,j/(points.length-1),t,hex,.88+.14*Math.cos(ang));}}
  for(let j=0;j<points.length-1;j++)for(let k=0;k<sides;k++){let a=start+j*(sides+1)+k,b=a+sides+1;idx.push(a,a+1,b+1,a,b+1,b);}
  // flat end caps, winding outward
  for(let end of [0,points.length-1]){let pt=points[end],other=points[end===0?1:end-1],normal=norm(pt.map((x,i)=>x-other[i])),center=p.length/3;vert(pt,normal,.5,.5,t,hex);for(let k=0;k<sides;k++){let a=start+end*(sides+1)+k;if(end===0)idx.push(center,a+1,a);else idx.push(center,a,a+1);}}
 }
 function blob(c,d,hex,t=1,rings=7,sides=12,ir=.07,rot=0){
  const base=p.length/3;
  for(let j=0;j<=rings;j++){let a=Math.PI*j/rings,sy=Math.cos(a),rr=Math.sin(a);
   for(let k=0;k<=sides;k++){let b=2*Math.PI*k/sides,rad=1+ir*(Math.sin(b*3+1.1)*Math.sin(a)+.45*Math.cos(b*5-a*3)),x=rr*Math.cos(b)*rad,z=rr*Math.sin(b)*rad;
    let xx=x*d[0],zz=z*d[2],co=Math.cos(rot),si=Math.sin(rot),nn=norm([x/d[0],sy/d[1],z/d[2]]);vert([c[0]+xx*co-zz*si,c[1]+sy*d[1],c[2]+xx*si+zz*co],[nn[0]*co-nn[2]*si,nn[1],nn[0]*si+nn[2]*co],k/sides,j/rings,t,hex,.86+.24*(sy+1)/2);
   }}
  for(let j=0;j<rings;j++)for(let k=0;k<sides;k++){let a=base+j*(sides+1)+k,b=a+sides+1;if(j>0)idx.push(a,a+1,b);if(j<rings-1)idx.push(a+1,b+1,b);}
 }
 function leaf(a,b,w,hex,t=1){
  let dir=norm(b.map((x,i)=>x-a[i])),side=norm(cross(dir,[0,1,0]));if(Math.hypot(...side)<.01)side=[1,0,0];let mid=a.map((x,i)=>(x+b[i])*.5);let verts=[a,mid.map((x,i)=>x+side[i]*w),b,mid.map((x,i)=>x-side[i]*w),[mid[0],mid[1]+w*.28,mid[2]]],base=p.length/3;let normal=norm(cross(verts[1].map((x,i)=>x-a[i]),verts[4].map((x,i)=>x-a[i])));for(let i=0;i<5;i++)vert(verts[i],normal,[.5,0,.5,1,.5][i],[0,.5,1,.5,.5][i],t,hex,i===4?1.1:.85);idx.push(base,base+1,base+4,base+1,base+2,base+4,base+2,base+3,base+4,base+3,base,base+4);
 }
 function tree(type){
  let trunk=type==="birch"?"c2ae8b":"80502f",dark=type==="birch"?"65574c":"634127",h=type==="pine"?2.75:type==="birch"?2.55:2.45;
  let lean=type==="birch"?.22:.10;
  tube([[0,-.06,0],[0,.24,0],[lean*.4,.82,.04],[lean,1.55,0],[lean*.7,h*.86,.02]],[.23,.17,.125,.075,.035],trunk,0,10);
  for(let i=0;i<5;i++){let a=i*2*Math.PI/5+.2;let x=Math.cos(a),z=Math.sin(a);tube([[x*.43,.025,z*.43],[x*.24,.09,z*.24],[x*.08,.32,z*.08]],[.04,.12,.1],trunk,0,7);}
  if(type==="pine"){
   for(let j=0;j<3;j++){let y=.97+j*.62,r=.94-j*.19;let pts=[[0,y-.28,0],[.035,y-.10,.01],[0,y+.08,0],[.03,y+.36,0],[0,y+.69,0]];tube(pts,[r*.78,r,r*.81,r*.48,.035],["376c49","4d8754","6c9e5c"][j],1,12);}
   blob([.01,2.8,0],[.22,.40,.23],"86ad62",1,5,10,.07);
  }else{
   for(let i=0;i<4;i++){let a=i*2*Math.PI/4+.35,x=Math.cos(a),z=Math.sin(a);tube([[lean*.4,.83,0],[lean+x*.30,1.30,z*.30],[lean+x*.65,1.64,z*.55]],[.075,.055,.025],trunk,0,8);}
   let cols=type==="birch"?["659b48","80b65b","9fc776"]:["397b49","559c57","78b666"];
   blob([lean,1.85,0],[.78,.74,.72],cols[0],1,8,14,.10);
   for(let i=0;i<5;i++){let a=i*Math.PI*2/5+.25;blob([lean+Math.cos(a)*.53,1.8+.13*Math.sin(i*2),Math.sin(a)*.49],[.53,.51,.50],cols[i%2],1,7,12,.10,a);}
   blob([lean+.06,2.34,-.08],[.60,.53,.59],cols[2],1,8,14,.09);
   if(type==="birch")for(let j=0;j<4;j++)blob([lean*.18,.33+j*.24,.12],[.10,.025,.045],dark,0,3,8,.03);
  }
 }
 if(["oak","pine","birch"].includes(name))tree(name);
 else if(name==="flowers"){
  for(let j=0;j<5;j++){let a=j*2.399,r=.1+.055*j,x=Math.cos(a)*r,z=Math.sin(a)*r,h=.21+.045*(j%3);tube([[x,0,z],[x+.025,h*.55,z],[x+.035,h,z]],[.016,.013,.009],"4b833e",5,6);leaf([x,h*.3,z],[x+.12,h*.6,z+.08],.035,"6b9d4c");leaf([x,h*.45,z],[x-.11,h*.75,z-.04],.034,"82ac4b");let c=[x+.035,h,z],petal=["fff0cb","f4b753","ef9bb1"][j%3];for(let i=0;i<5;i++){let b=i*Math.PI*2/5;blob([c[0]+.063*Math.cos(b),c[1]+.014,c[2]+.063*Math.sin(b)],[.053,.022,.038],petal,3,4,8,.02,b);}blob([c[0],c[1]+.028,c[2]],[.041,.025,.041],"d9a03d",3,4,8,.03);}
 }else if(name==="grass"||name==="reeds"){
  for(let j=0;j<(name==="grass"?9:7);j++){let a=j*2.399,x=Math.cos(a),z=Math.sin(a),h=(name==="grass"?.25:.68)*(0.65+.5*(j%4)/3);leaf([x*.04,0,z*.04],[x*h*.54,h,z*h*.54],name==="grass"?.037:.048,["679a45","8db55d","4f884b"][j%3],5);if(name==="reeds"&&j%2===0){tube([[x*.05,0,z*.05],[x*.16,h,z*.16]],[.012,.009],"769c51",5,6);blob([x*.16,h+.045,z*.16],[.037,.105,.037],"976a3b",0,5,8,.03);}}
 }else if(name==="mushrooms"){
  for(let j=0;j<3;j++){let a=j*2.399,x=Math.cos(a)*.16,z=Math.sin(a)*.15,h=.18+.045*j,r=.12+.025*j;tube([[x,0,z],[x+.015,h,z]],[.045,.032],"e6d5ad",3,8);blob([x+.015,h,z],[r,r*.49,r],"c76f44",3,6,12,.06);for(let k=0;k<4;k++){let b=k*1.57+.5;blob([x+.015+Math.cos(b)*r*.48,h+r*.43,z+Math.sin(b)*r*.48],[.021,.012,.021],"f4dbb6",3,3,6,.02);}}
 }else if(name==="boulders"){
  blob([0,.29,0],[.53,.38,.43],"a29b86",4,6,10,.18,.3);blob([.47,.15,.22],[.28,.24,.24],"c3b89b",4,5,9,.15,1.1);blob([-.23,.48,-.06],[.28,.12,.24],"739957",1,4,10,.14);blob([.18,.56,.10],[.19,.08,.17],"86ad60",1,4,8,.1);
 }
 const tex=texture();let json={asset:{version:"2.0",generator:"MAYHEM textured nature kit"},scene:0,scenes:[{nodes:[0]}],nodes:[{mesh:0,name}],meshes:[{primitives:[]}],materials:[{name:"Nature atlas",doubleSided:true,pbrMetallicRoughness:{baseColorTexture:{index:0},metallicFactor:0,roughnessFactor:.92}}],textures:[{source:0,sampler:0}],samplers:[{magFilter:9729,minFilter:9987,wrapS:33071,wrapT:33071}],images:[],buffers:[{byteLength:0}],bufferViews:[],accessors:[]};let chunks=[],offset=0;
 function view(bytes,target){let pad=(4-bytes.length%4)%4,i=json.bufferViews.length;json.bufferViews.push({buffer:0,byteOffset:offset,byteLength:bytes.length,...(target?{target}:{})});chunks.push(bytes,new Uint8Array(pad));offset+=bytes.length+pad;return i;}
 function acc(v,type,arity,ind=false){let bytes=new Uint8Array(ind?new Uint16Array(v).buffer:new Float32Array(v).buffer),i=json.accessors.length;let a={bufferView:view(bytes,ind?34963:34962),componentType:ind?5123:5126,count:v.length/arity,type};if(v===p){a.min=[0,1,2].map(i=>v.reduce((m,x,k)=>k%3===i?Math.min(m,x):m,Infinity));a.max=[0,1,2].map(i=>v.reduce((m,x,k)=>k%3===i?Math.max(m,x):m,-Infinity));}json.accessors.push(a);return i;}
 if(!idx.length||p.length/3>=65536)throw Error(name+" invalid geometry");
 json.meshes[0].primitives.push({attributes:{POSITION:acc(p,"VEC3",3),NORMAL:acc(n,"VEC3",3),TEXCOORD_0:acc(uv,"VEC2",2),COLOR_0:acc(color,"VEC4",4)},indices:acc(idx,"SCALAR",1,true),material:0});json.images.push({bufferView:view(tex),mimeType:"image/png"});json.buffers[0].byteLength=offset;
 let raw=JSON.stringify(json),js=new Uint8Array(raw.length+(4-raw.length%4)%4);js.fill(32);for(let i=0;i<raw.length;i++)js[i]=raw.charCodeAt(i);
 let out=new Uint8Array(28+js.length+offset),dv=new DataView(out.buffer);dv.setUint32(0,0x46546c67,true);dv.setUint32(4,2,true);dv.setUint32(8,out.length,true);dv.setUint32(12,js.length,true);dv.setUint32(16,0x4e4f534a,true);out.set(js,20);let pos=20+js.length;dv.setUint32(pos,offset,true);dv.setUint32(pos+4,0x004e4942,true);pos+=8;for(let ch of chunks){out.set(ch,pos);pos+=ch.length;}return {out,triangles:idx.length/3};
}
const names=["oak","pine","birch","flowers","grass","reeds","mushrooms","boulders"];
mkdirSync('assets_3d/environment/nature',{recursive:true});for(const name of names){let m=buildNature(name);writeFileSync(`assets_3d/environment/nature/${name}.glb`,m.out);console.log(name,m.triangles,m.out.length);}
