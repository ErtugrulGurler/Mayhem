import {readFileSync} from 'node:fs';
import {inflateSync} from 'node:zlib';
import assert from 'node:assert/strict';
for(const name of ["oak","pine","birch","flowers","grass","reeds","mushrooms","boulders"]){
 const f=readFileSync("assets_3d/environment/nature/"+name+".glb");
 assert.equal(f.readUInt32LE(0),0x46546c67);assert.equal(f.readUInt32LE(8),f.length);
 const jl=f.readUInt32LE(12),j=JSON.parse(f.subarray(20,20+jl).toString()),bin=f.subarray(28+jl);
 const p=j.meshes[0].primitives[0],a=p.attributes;
 assert.ok(a.NORMAL!==undefined&&a.TEXCOORD_0!==undefined&&a.COLOR_0!==undefined);
 assert.ok(j.accessors[p.indices].count/3>0&&j.accessors[p.indices].count/3<2000);
 assert.equal(j.materials[0].pbrMetallicRoughness.baseColorTexture.index,0);
 const view=j.bufferViews[j.images[0].bufferView],png=bin.subarray(view.byteOffset,view.byteOffset+view.byteLength);
 assert.equal(png.readUInt32BE(16),128);assert.equal(png.readUInt32BE(20),128);
 let i=8,ch=[];while(i<png.length){const n=png.readUInt32BE(i);if(png.toString("ascii",i+4,i+8)==="IDAT")ch.push(png.subarray(i+8,i+8+n));i+=12+n;}
 const pixels=inflateSync(Buffer.concat(ch));assert.equal(pixels.length,128*385);assert.ok(new Set(pixels).size>20);
 assert.ok(f.length<160000);console.log(name,"OK",j.accessors[p.indices].count/3,"triangles");
}
