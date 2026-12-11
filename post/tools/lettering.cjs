/* Original title artwork. Two engraved halves register on the last orchestral hit. */
const {createCanvas,Path2D,GlobalFonts} = require('@napi-rs/canvas');
const fs=require('node:fs'), path=require('node:path');
const out=(file,c)=>fs.writeFileSync(path.join(__dirname,'../assets',file+'.png'),c.toBuffer('image/png'));
const glyphs={
  B:[66,'M0 0H53L65 12V41L57 49L66 58V87L53 100H0Z M19 17V41H42L46 37V21L42 17Z M19 57V83H42L47 78V62L42 57Z'],
  R:[69,'M0 0H54L66 12V51L54 63L70 100H49L34 64H20V100H0Z M20 17V47H42L46 43V21L42 17Z'],
  E:[59,'M0 0H59V18H20V41H51V58H20V82H59V100H0Z'],
  A:[77,'M0 100L25 0H52L77 100H56L52 81H25L21 100Z M29 64H48L38.5 19Z'],
  K:[70,'M0 0H20V43L47 0H70L39 46L71 100H48L26 62L20 70V100H0Z'],
  W:[108,'M0 0H20L31 70L44 0H64L77 70L88 0H108L89 100H65L54 41L43 100H19Z'],
  T:[66,'M0 0H66V18H43V100H23V18H0Z']
};
let state=5371;
const random=()=>((state=(1664525*state+1013904223)>>>0)/4294967296);
const word='BREAKWATER', gaps=[18,18,12,13,11,5,2,16,18,0];
const W=3200,H=540;
const stencil=createCanvas(W,H);
const ink=stencil.getContext('2d');
const width=word.split('').reduce((n,ch,i)=>n+glyphs[ch][0]+gaps[i],0);
ink.save();
ink.translate(W/2,H/2);ink.scale(3.58,3.92);ink.translate(-width/2,-50);
for(let i=0;i<word.length;i++){
 const [advance,d]=glyphs[word[i]];
 ink.fillStyle='white'; ink.fill(new Path2D(d),'evenodd');
 ink.translate(advance+gaps[i],0);
}
ink.restore();
const h=ink.getImageData(0,0,W,H);
const alpha=(x,y)=>h.data[(Math.max(0,Math.min(H-1,y))*W+Math.max(0,Math.min(W-1,x)))*4+3]/255;
const fields=[];
for(const s of [3,11,37,82,211]){
 const w=Math.ceil(W/s)+3,z=Math.ceil(H/s)+3;
 const n=Float32Array.from({length:w*z},()=>random()-.5);
 fields.push((x,y)=>{
    const u=x/s,v=y/s,i=Math.floor(u),j=Math.floor(v),f=u-i,g=v-j,k=j*w+i;
    return (n[k]*(1-f)+n[k+1]*f)*(1-g)+(n[k+w]*(1-f)+n[k+w+1]*f)*g;
 });
}
const top=createCanvas(W,H),btm=createCanvas(W,H);
const c1=top.getContext('2d'),c2=btm.getContext('2d');
const a=c1.createImageData(W,H), b=c2.createImageData(W,H);
for(let x=0;x<W;x++){
 const streak=random()*8-4;
 const line=H*.68-x*.048;
 for(let y=0;y<H;y++){
    const i=4*(y*W+x), coverage=h.data[i+3];
    if(!coverage || Math.abs(y-line)<4.5) continue;
    const t=y/H,p=y<line?a.data:b.data;
    const rough=fields[0](x,y)*29+fields[1](x,y)*22+fields[2](x,y)*35+fields[3](x,y)*28+fields[4](x,y)*29;
    const edge=(alpha(x+3,y+3)-alpha(x-3,y-3))*46;
    const u= Math.abs(y-line);
    const lip=u<7?35:(u<13?-16:0);
    const key=240-83*t+26*Math.cos(t*7-1.7)+rough+edge+lip+streak+(random()-.5)*26;
    const pits=(random()<.019?random()*.81:0)+(rough<-32?.42:0);
    const f=Math.max(.15,1-pits);
    p[i]=(key-10)*f;p[i+1]=(key+1)*f;p[i+2]=(key+4)*f;p[i+3]=coverage;
 }
}
c1.putImageData(a,0,0);c2.putImageData(b,0,0);
for(let j=0;j<920;j++){
 const x=random()*W,y=random()*H,r=random()**4*85+2;
 for(const c of [c1,c2]){
 c.globalCompositeOperation='source-atop';c.lineWidth=.5+random()*1.8;
 c.strokeStyle='rgba(11,23,28,'+(random()*.6)+')';c.beginPath();c.moveTo(x,y);
 c.lineTo(x+r,y+(random()-.6)*r*.72);c.stroke();
 }
}
out('mark-north',top);out('mark-south',btm);
const gameLogo=createCanvas(1800,304),logo=gameLogo.getContext('2d');
logo.imageSmoothingQuality='high';
logo.drawImage(top,0,0,1800,304);
logo.drawImage(btm,0,0,1800,304);
out('title',gameLogo);
const loc=createCanvas(1320,142),ctx=loc.getContext('2d');
GlobalFonts.registerFromPath('C:/Windows/Fonts/ARIALNB.TTF','Locator');
ctx.fillStyle='#ff873a';
for(let i=0;i<3;i++){
 ctx.beginPath();ctx.moveTo(5+24*i,98);ctx.lineTo(28+24*i,40);ctx.lineTo(42+24*i,40);ctx.lineTo(19+24*i,98);ctx.fill();
}
ctx.fillStyle='#f3f6f5';ctx.font='bold 72px Locator';
let x=130;
for(const ch of 'NORTH ATLANTIC'){
 ctx.fillText(ch,x,95);x+=ctx.measureText(ch).width+13;
}
out('location',loc);
const thumb=createCanvas(1200,545),ct=thumb.getContext('2d');
ct.fillStyle='#05090b';ct.fillRect(0,0,1200,545);ct.drawImage(top,100,160,1000,168.75);ct.drawImage(btm,100,160,1000,168.75);
ct.drawImage(loc,68,405,470,50.6);
fs.writeFileSync(path.join(__dirname,'../review/lettering.png'),thumb.toBuffer('image/png'));
