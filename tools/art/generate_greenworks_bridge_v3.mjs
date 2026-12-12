import { writeFileSync, mkdirSync } from 'node:fs';

function pngTexture(m){
 const N=64, raw=[];
 for(let y=0;y<N;y++){raw.push(0);for(let x=0;x<N;x++){
  let noise=((Math.imul(x+17,374761393)^Math.imul(y+31,668265263))>>>24)/255-.5;
  let grain=Math.sin((x+2*Math.sin(y*.12))*1.1)+.5*Math.sin(x*2.7+y*.08);
  let v=m===3? .86+.11*Math.sin((x+y*2)*.65)+noise*.07:m===4? .88+noise*.22+.07*Math.sin(x*.32)*Math.sin(y*.39):m===6? .88+.045*Math.cos(x*Math.PI)+.045*Math.cos(y*Math.PI)+.025*Math.sin(x*.41+y*.23)+noise*.06:m===7?.86+noise*.24:m===5?.94+noise*.07:.78+.135*grain+noise*.045;
  let q=Math.round(Math.max(0,Math.min(1,v))*255);raw.push(q,q,q);
 }}
 const be=n=>[(n>>>24)&255,(n>>>16)&255,(n>>>8)&255,n&255];
 function chunk(name,data){let a=[...name].map(c=>c.charCodeAt(0)).concat(data),crc=0xffffffff;for(let b of a){crc^=b;for(let k=0;k<8;k++)crc=(crc>>>1)^((crc&1)?0xedb88320:0);}return [...be(data.length),...a,...be((crc^0xffffffff)>>>0)];}
 let z=[0x78,0x01,1,raw.length&255,raw.length>>>8,(~raw.length)&255,((~raw.length)>>>8)&255,...raw],a=1,b=0;for(let q of raw){a=(a+q)%65521;b=(b+a)%65521;}z.push(...be((b<<16)|a));
 return new Uint8Array([137,80,78,71,13,10,26,10,...chunk("IHDR",[...be(N),...be(N),8,2,0,0,0]),...chunk("IDAT",z),...chunk("IEND",[])]);
}

function buildBridge(){
 const mats=[["Honey timber",[.65,.34,.145]],["Light timber",[.82,.49,.23]],["Dark cedar",[.30,.13,.055]],["Rope",[.81,.65,.35]],["River stone",[.40,.39,.32]],["Copper",[.55,.26,.09]],["Red cloth",[.73,.13,.08]],["Moss",[.22,.40,.13]],["Wood grain",[.47,.22,.09]]];
 const groups=mats.map(()=>({p:[],n:[],uv:[],i:[]}));
 const height=x=>.16*Math.min(1,Math.max(0,(7.5-Math.abs(x))/1.5));
 const norm=v=>{let l=Math.hypot(...v)||1;return v.map(x=>x/l)};
 const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
 function box(m,c,d,r=.04,angle=0,deck=false){
  let g=groups[m],h=d.map(x=>x/2);r=Math.min(r,...h.map(x=>x*.8));
  for(let a=0;a<3;a++)for(let s of [-1,1]){
   let j=(a+1)%3,k=(a+2)%3,base=g.p.length/3;
   let grid=i=>[-h[i],-h[i]+r,h[i]-r,h[i]];
   for(let v=0;v<4;v++)for(let u=0;u<4;u++){
    let p=[0,0,0];p[a]=s*h[a];p[j]=grid(j)[u];p[k]=grid(k)[v];
    let inner=p.map((q,i)=>Math.max(-h[i]+r,Math.min(h[i]-r,q))),n=norm(p.map((q,i)=>q-inner[i]));
    p=inner.map((q,i)=>q+n[i]*r);
    let co=Math.cos(angle),si=Math.sin(angle);let x=p[0]*co-p[1]*si+c[0],y=p[0]*si+p[1]*co+c[1],z=p[2]+c[2];
    let nn=[n[0]*co-n[1]*si,n[0]*si+n[1]*co,n[2]];
    if(deck){y+=height(x)-.16;let slope=Math.abs(x)>6&&Math.abs(x)<7.5?-.16/1.5*Math.sign(x):0;nn=norm([nn[0]-slope*nn[1],nn[1],nn[2]]);}
    g.p.push(x,y,z);g.n.push(...nn);g.uv.push(p[j]/Math.max(d[j],.001)+.5,p[k]/Math.max(d[k],.001)+.5);
   }
   for(let v=0;v<3;v++)for(let u=0;u<3;u++){let i=base+4*v+u;g.i.push(...(s===1?[i,i+1,i+5,i,i+5,i+4]:[i,i+5,i+1,i,i+4,i+5]));}
  }
 }
 function rod(m,a,b,r,sections=8){
  let g=groups[m],axis=norm(b.map((v,i)=>v-a[i])),u=norm(cross(axis,Math.abs(axis[1])>.9?[1,0,0]:[0,1,0])),v=cross(axis,u),base=g.p.length/3;
  for(let j=0;j<2;j++)for(let k=0;k<=sections;k++){let t=k*Math.PI*2/sections,n=u.map((x,i)=>x*Math.cos(t)+v[i]*Math.sin(t)),c=j?b:a;g.p.push(...c.map((x,i)=>x+r*n[i]));g.n.push(...n);g.uv.push(k/sections,j);}
  for(let k=0;k<sections;k++){let i=base+k,j=i+sections+1;g.i.push(i,j+1,i+1,i,j,j+1);}
 }
 // Continuous open deck; each board has bevels and subtle grain. X is crossing direction.
 for(let i=0;i<24;i++){let x=-7.1875+i*.625;box(i%4===0?1:0,[x,.08,0],[.625,.16,3.7],.018,0,true);
  if(i%2===0){let z=(i%5-2)*.27;box(8,[x,.161,z],[.22,.004,.028],.001,0,true);}
 }
 // Longitudinal load-bearing rails beneath the deck, with mirrored supports.
 for(let side of [-1,1]){
  let z=side*1.24;box(2,[0,-.18,z],[12,.36,.30],.065);
  for(let x of [-6.7,-3.35,0,3.35,6.7]){
   let y=height(x);
   box(2,[x,y+.43,side*1.76],[.25,.94,.25],.055);
   box(1,[x,y+.94,side*1.76],[.34,.13,.34],.035);
   box(5,[x,y+.30,side*1.76],[.28,.11,.28],.025);
  }
  for(let i=0;i<4;i++){let x0=-6.7+3.35*i,x1=x0+3.35;
   for(let tier of [.49,.82])for(let k=0;k<6;k++){let f=k/6,t=(k+1)/6;const p=q=>[x0+(x1-x0)*q,height(x0+(x1-x0)*q)+tier-.19*4*q*(1-q),side*1.76];rod(3,p(f),p(t),.055);}
  }
  for(let x of [-4.9,0,4.9]){
   let top=[x,-.16,z],bottom=[x,-.92,side*.72];rod(2,top,bottom,.115,10);
   if(side===1) box(2,[x,-.89,0],[.28,.18,2.0],.045);
  }
  for(let x of [-6.9,6.9]){
   // Abutments are below deck or outside the passage, never across the mouth.
   box(4,[x,-.34,side*1.46],[1.13,.66,.78],.16);
   box(7,[x,-.06,side*2.0],[.65,.25,.45],.10);
  }
 }
 // Cross beams and longitudinal diagonal braces end below deck.
 for(let x of [-4.9,0,4.9])box(2,[x,-.21,0],[.36,.26,3.03],.055);
 for(let side of [-1,1])for(let x of [-4.9,0]){
  rod(2,[x,-.82,side*1.24],[x+4.9,-.13,side*1.24],.10,8);
  rod(2,[x,-.13,side*1.24],[x+4.9,-.82,side*1.24],.10,8);
 }
 // Chibi identity: red pennants on opposite outer entry posts, brass bolt caps.
 for(let s of [-1,1]){
  let x=s*6.7,z=s*1.76,y=height(x);
  rod(2,[x,y+.90,z],[x,y+1.65,z],.055,10);
  box(5,[x,y+1.66,z],[.18,.13,.18],.045);
  let g=groups[6],base=g.p.length/3;
  for(let p of [[x,y+1.57,z],[x-s*.57,y+1.44,z],[x,y+1.20,z]]){g.p.push(...p);g.n.push(0,0,s);g.uv.push((p[0]-x)*s/-.57,(p[1]-y-1.20)/.37);}
  g.i.push(base,base+1,base+2);
 }
 let json={asset:{version:"2.0",generator:"MAYHEM bridge v3 deterministic"},scene:0,scenes:[{nodes:[0]}],nodes:[{mesh:0,name:"Greenworks Bridge V3"}],meshes:[{primitives:[]}],materials:mats.map(([name,col],i)=>({name,pbrMetallicRoughness:{baseColorFactor:[...col,1],metallicFactor:i===5?.35:0,roughnessFactor:.82},doubleSided:i===6})),buffers:[{byteLength:0}],bufferViews:[],accessors:[]};
 let chunks=[],offset=0,triangles=0;
 function acc(values,type,component,arity,target){let data=component===5123?new Uint16Array(values):new Float32Array(values);let bytes=new Uint8Array(data.buffer);let pad=(4-bytes.length%4)%4;let vi=json.bufferViews.length;json.bufferViews.push({buffer:0,byteOffset:offset,byteLength:bytes.length,target});chunks.push(bytes,new Uint8Array(pad));offset+=bytes.length+pad;let a={bufferView:vi,componentType:component,count:values.length/arity,type};if(type==="VEC3"&&target===34962){a.min=[0,1,2].map(i=>values.reduce((m,v,k)=>k%3===i?Math.min(m,v):m,Infinity));a.max=[0,1,2].map(i=>values.reduce((m,v,k)=>k%3===i?Math.max(m,v):m,-Infinity));}json.accessors.push(a);return json.accessors.length-1;}
 for(let m=0;m<groups.length;m++){let g=groups[m];if(!g.i.length)continue;if(g.p.length/3>=65536)throw Error("Index limit");triangles+=g.i.length/3;json.meshes[0].primitives.push({attributes:{POSITION:acc(g.p,"VEC3",5126,3,34962),NORMAL:acc(g.n,"VEC3",5126,3,34962),TEXCOORD_0:acc(g.uv,"VEC2",5126,2,34962)},indices:acc(g.i,"SCALAR",5123,1,34963),material:m});}
 json.images=[];json.textures=[];json.samplers=[{magFilter:9729,minFilter:9987,wrapS:10497,wrapT:10497}];
 for(let m=0;m<mats.length;m++){let bytes=pngTexture(m),pad=(4-bytes.length%4)%4,vi=json.bufferViews.length;json.bufferViews.push({buffer:0,byteOffset:offset,byteLength:bytes.length});chunks.push(bytes,new Uint8Array(pad));offset+=bytes.length+pad;json.images.push({bufferView:vi,mimeType:"image/png"});json.textures.push({source:m,sampler:0});json.materials[m].pbrMetallicRoughness.baseColorTexture={index:m};}
 json.buffers[0].byteLength=offset;let raw=JSON.stringify(json),js=new Uint8Array(raw.length+(4-raw.length%4)%4);js.fill(32);for(let i=0;i<raw.length;i++)js[i]=raw.charCodeAt(i);
 let out=new Uint8Array(28+js.length+offset),dv=new DataView(out.buffer);dv.setUint32(0,0x46546c67,true);dv.setUint32(4,2,true);dv.setUint32(8,out.length,true);dv.setUint32(12,js.length,true);dv.setUint32(16,0x4e4f534a,true);out.set(js,20);let p=20+js.length;dv.setUint32(p,offset,true);dv.setUint32(p+4,0x004e4942,true);p+=8;for(let ch of chunks){out.set(ch,p);p+=ch.length;}return {out,triangles,materials:groups.filter(g=>g.i.length).length};
}

const m=buildBridge(); mkdirSync('assets_3d/environment',{recursive:true}); writeFileSync('assets_3d/environment/greenworks_bridge_v3.glb',m.out); console.log(`Bridge: ${m.triangles} triangles, ${m.materials} materials, ${m.out.length} bytes`);
