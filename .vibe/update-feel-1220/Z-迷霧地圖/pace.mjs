// 正式版節奏試算：一個地區是正方形，24 樣發現：FIX 樣固定在格子上、會露出動靜，其餘出發時抽（連兩趟沒發現，下一趟一定有）。沒東西的格子有一部分是腳印（指出最近的發現在哪個方向）。
// 用法：node pace.mjs [邊長 11] [固定幾樣 10] [平常抽到的機會 0.1]
const S=+(process.argv[2]||11),M=(S-1)/2,H=M*S+M,ALL=[...Array(S*S).keys()],xy=i=>[i%S,Math.floor(i/S)];
const gap=(a,b)=>{const[x,y]=xy(a),[u,v]=xy(b);return Math.abs(x-u)+Math.abs(y-v)};
const near=ALL.map(i=>ALL.filter(j=>gap(i,j)===1));
const dice=s=>{let a=s>>>0;return()=>{a=(a+0x6D2B79F5)>>>0;let t=a;t=Math.imul(t^(t>>>15),t|1);t^=t+Math.imul(t^(t>>>7),t|61);return((t^(t>>>14))>>>0)/4294967296}};
function world(r,apart){for(;;){
  const kind=Array(S*S).fill("sight");kind[H]="camp";
  const start=near[H].map(i=>[r(),i]).sort((a,b)=>a[0]-b[0]).map(p=>p[1]);
  const put=start.slice(0,1);put.forEach(i=>kind[i]="find");        // 家旁邊四格有一格固定有東西；第一趟不管走哪格都一定帶東西回來
  const pool=ALL.filter(i=>kind[i]==="sight"&&gap(i,H)>=2).map(i=>[gap(i,H)*.35+r()*6,i]).sort((a,b)=>a[0]-b[0]).map(p=>p[1]);
  for(const i of pool){if(put.length>=FIX)break;if(put.every(j=>gap(i,j)>=apart)){put.push(i);kind[i]="find"}}
  if(put.length<FIX)continue;
  const flat=ALL.filter(i=>kind[i]==="sight"&&gap(i,H)>=3).map(i=>[r(),i]).sort((a,b)=>a[0]-b[0]).map(p=>p[1]),base=[];
  for(const i of flat)if(base.length<4&&base.every(j=>gap(i,j)>=5)){base.push(i);kind[i]="base"}
  ALL.forEach(i=>{if(kind[i]==="sight"&&r()<.4)kind[i]="track"});
  const sign=ALL.map(i=>kind[i]==="base"||kind[i]==="find");
  return{kind,sign}}}
const FIX=+(process.argv[3]||10),LUCK=+(process.argv[4]||.1);
const steps=m=>m<10?0:Math.min(4,Math.max(1,Math.floor((m+5)/25)));
function play(seed,len,apart,follow){
  const r=dice(seed),w=world(r,apart),open=new Set([H]);let last=H,finds=0,trips=0,dry=0,top=0,at12=0,at18=0,useful=0,hints=new Set(),carry=0,loose=24-FIX;
  while(finds<24&&trips<400){trips++;let got=false,any=false;const m=len+carry,n=steps(m);carry=n?0:m;
    for(let k=0;k<n;k++){
      const edge=ALL.filter(i=>!open.has(i)&&near[i].some(j=>open.has(j)));if(!edge.length)break;
      const goals=r()<follow?ALL.filter(i=>!open.has(i)&&(hints.has(i)||w.sign[i]&&[...open].some(o=>gap(o,i)<=2))):[];
      const sc=i=>(goals.length?Math.min(...goals.map(g=>gap(i,g)))*10:0)+gap(i,last)+r()*3;
      const i=edge.map(e=>[sc(e),e]).sort((a,b)=>a[0]-b[0])[0][1];open.add(i);last=i;hints.delete(i);
      if(w.kind[i]==="find"){finds++;got=any=true}
      if(w.kind[i]==="base")any=true;
      if(w.kind[i]==="track"){any=true;const t=ALL.filter(j=>!open.has(j)&&w.kind[j]==="find").sort((a,b)=>gap(a,i)-gap(b,i))[0];if(t!==undefined)hints.add(t)}}
    if(n&&!got&&loose&&(trips===1||dry>=2||r()<LUCK)){loose--;finds++;got=any=true}
    dry=got?0:dry+1;top=Math.max(top,dry);if(any)useful++;if(!at12&&finds>=12)at12=trips;if(!at18&&finds>=18)at18=trips}
  return{trips,top,at12,at18,useful:useful/trips,tiles:open.size-1}}
const q=(a,p)=>a.sort((x,y)=>x-y)[Math.floor(a.length*p)];
for(const[label,len,perWeek]of[["輕度 25 分、一週 8 趟",25,8],["一般 25 分、一週 27 趟",25,27],["重度 25 分、一週 72 趟",25,72],["長的 50 分、一週 15 趟",50,15],["短的 15 分、一週 30 趟",15,30]])
 for(const follow of[.8,.3]){const R=[...Array(400)].map((_,s)=>play(s+1,len,2,follow)),a=k=>q(R.map(x=>x[k]),.5);
  console.log(`${label}｜${follow>.5?"會追動靜":"大多亂走"}：24 樣 ${a("trips")} 趟＝${(a("trips")/perWeek).toFixed(1)} 週；前 12 樣 ${a("at12")} 趟、前 18 樣 ${a("at18")} 趟；最長連續沒發現 中位 ${a("top")}、最差一成 ${q(R.map(x=>x.top),.9)}；有事發生的趟 ${(a("useful")*100).toFixed(0)}%；走開 ${a("tiles")} 格`)}
