import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import {inflateSync} from 'node:zlib';
const b=readFileSync('assets_3d/environment/greenworks_bridge_v3.glb');
assert.equal(b.readUInt32LE(0),0x46546c67);assert.equal(b.readUInt32LE(8),b.length);
const n=b.readUInt32LE(12),g=JSON.parse(b.subarray(20,20+n).toString()),bin=b.subarray(28+n);
assert.ok(b.length<650000);assert.equal(g.images.length,9);
for(const m of g.materials)assert.ok(g.textures[m.pbrMetallicRoughness.baseColorTexture.index]);
for(const [imageIndex,im] of g.images.entries()){const v=g.bufferViews[im.bufferView],p=bin.subarray(v.byteOffset,v.byteOffset+v.byteLength);assert.equal(p.readUInt32BE(0),0x89504e47);assert.equal(p.readUInt32BE(16),64);assert.equal(p.readUInt32BE(20),64);let pos=8,parts=[];while(pos<p.length){let l=p.readUInt32BE(pos),tag=p.toString('ascii',pos+4,pos+8);if(tag==='IDAT')parts.push(p.subarray(pos+8,pos+8+l));pos+=12+l;}const raw=inflateSync(Buffer.concat(parts));assert.equal(raw.length,64*(1+64*3));const pixels=[];for(let y=0;y<64;y++){assert.equal(raw[y*193],0);for(let x=0;x<64;x++)pixels.push(raw[y*193+1+x*3]);}assert.ok(new Set(pixels).size>8,`Texture ${imageIndex} (${g.materials[imageIndex].name}) lacks tonal variation`);}
let triangles=0;for(const p of g.meshes[0].primitives){triangles+=g.accessors[p.indices].count/3;assert.ok(g.accessors[p.attributes.TEXCOORD_0]);}assert.ok(triangles<11222);console.log('BRIDGE_TEXTURE_OK',triangles,b.length);
