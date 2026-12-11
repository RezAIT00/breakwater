/* Matching game icon. ICO entries are independent PNG streams, including the 16px version. */
const {createCanvas, Path2D}=require('@napi-rs/canvas');
const path=require('node:path'),fs=require('node:fs');
const d=path.join(__dirname,'../assets');
const w='M0 0H20L31 70L44 0H64L77 70L88 0H108L89 100H65L54 41L43 100H19Z';
function icon(res){
 const c=createCanvas(res,res),p=c.getContext('2d');
 p.scale(res/256,res/256);
 p.beginPath();p.roundRect(5,5,246,246,45);
 let bg=p.createLinearGradient(0,0,44,254);bg.addColorStop(0,'#293b42');bg.addColorStop(1,'#040608');
 p.fillStyle=bg;p.fill();
 p.strokeStyle='#85a1aa';p.lineWidth=2.1;p.stroke();p.clip();
 let ink=p.createLinearGradient(0,28,5,145);ink.addColorStop(0,'#ffffff');ink.addColorStop(1,'#d4e5e7');
 let amber=p.createLinearGradient(10,142,10,229);amber.addColorStop(0,'#ff9d40');amber.addColorStop(1,'#e34319');
 for (const dir of [-1,1]){
   p.save();const g=res<=32?7.5:4.2;
   p.beginPath();p.moveTo(0,157+dir*g);p.lineTo(256,121+dir*g);
   p.lineTo(256,dir>0?256:0);p.lineTo(0,dir>0?256:0);p.closePath();p.clip();
   p.fillStyle=dir>0?amber:ink;
   p.translate(31+dir*2.4,43);p.scale(1.795,1.70);p.fill(new Path2D(w));p.restore();
 }
 return c.toBuffer('image/png');
}
fs.writeFileSync(path.join(d,'breakwater.png'),icon(256));
const sizes=[16,24,32,48,64,128,256], list=sizes.map(icon), head=Buffer.alloc(6+16*sizes.length);
head.writeUInt16LE(1,2);head.writeUInt16LE(sizes.length,4);
let offset=head.length;
sizes.forEach((s,i)=>{
 const j=6+i*16;head[j]=head[j+1]=s%256;
 head.writeUInt16LE(1,j+4);head.writeUInt16LE(32,j+6);
 head.writeUInt32LE(list[i].length,j+8);head.writeUInt32LE(offset,j+12);offset+=list[i].length;
});
fs.writeFileSync(path.join(d,'breakwater.ico'),Buffer.concat([head,...list]));
